library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use std.textio.all;

entity udp_tx is
    generic (
        LONG       : integer := 64;          -- bytes de carga (>= 18)
        AW         : integer := 6;           -- bits de dirección de la RAM
        REG_RAM    : integer := 1;           -- registro tras la BRAM (0 o 1)
        MAC_DST    : std_logic_vector(47 downto 0) := X"FFFF_FFFF_FFFF";
        MAC_SRC    : std_logic_vector(47 downto 0) := X"0200_0000_0030";
        IP_SRC     : std_logic_vector(31 downto 0) := X"C0A8_0A1E"; -- 192.168.10.30
        IP_DST     : std_logic_vector(31 downto 0) := X"C0A8_0A01"; -- 192.168.10.1
        PUERTO_SRC : std_logic_vector(15 downto 0) := X"3000";
        PUERTO_DST : std_logic_vector(15 downto 0) := X"3001";
        TTL        : integer := 64
    );
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        escribe   : in  std_logic;
        dir       : in  unsigned(AW-1 downto 0);
        dato      : in  std_logic_vector(7 downto 0);
        envia     : in  std_logic;
        ocupado   : out std_logic;
        txd       : out std_logic_vector(7 downto 0);
        tx_en     : out std_logic
    );
end udp_tx;

architecture Behavioral of udp_tx is

    -- posiciones (en bytes) dentro de la trama
    constant CAB : integer := 8 + 42;                 -- preámbulo, SFD y cabeceras
    constant FIN : integer := CAB + LONG + 4;         -- primer byte después del FCS
    constant TOT : integer := FIN + 11;               -- + hueco (12 con el reposo)
    constant LON_IP : integer := 20 + 8 + LONG;
    constant LON_UDP : integer := 8 + LONG;

    function pliega(s: unsigned(31 downto 0)) return unsigned is
        variable t: unsigned(31 downto 0);
    begin
        t := s(15 downto 0) + s(31 downto 16);
        return (t(15 downto 0) + t(16));
    end function;

    constant SUMA_FIJA : unsigned(31 downto 0) := X"4500" + LON_IP + X"4000"
        + to_unsigned(TTL, 8) & "17" & IP_SRC(31 downto 16) & IP_SRC(15 downto 0)
        & IP_DST(31 downto 16) & IP_DST(15 downto 0);
    constant C_IP : unsigned(15 downto 0) := pliega(SUMA_FIJA);

    -- RAM de la carga: escritura y lectura síncronas (una BRAM); con REG_RAM
    -- hay un registro más a la salida y se lee un byte por delante
    type mem_t is array(0 to 2**AW-1) of std_logic_vector(7 downto 0);
    signal mem : mem_t;
    signal leido, leido2 : std_logic_vector(7 downto 0);
    signal dir_lee : unsigned(AW-1 downto 0);

    -- etapa A: contador de posición, identificación y suma de la cabecera
    signal activo : std_logic := '0';
    signal pos : unsigned(10 downto 0) := (others => '0');
    signal ident : unsigned(15 downto 0) := (others => '0');
    signal suma : unsigned(16 downto 0) := (others => '0');

    -- etapa B: qué byte toca (la RAM lee a la vez)
    constant PRE : integer := 3;
    constant SFD : integer := 4;
    constant CABE : integer := 5;
    constant CARGA : integer := 6;
    constant FCS : integer := 7;
    constant NADA : integer := 8;
    signal tipo : unsigned(2 downto 0) := (others => '0');
    signal b_cab : std_logic_vector(7 downto 0);
    signal k_fcs : unsigned(5 downto 0);

    -- etapa C: byte de salida y CRC-32 (8 bits por ciclo, hdl/29c-crc) de
    -- todo lo que va entre el SFD y el FCS; nc ya sale complementado
    signal carga : std_logic_vector(7 downto 0);
    signal b : std_logic_vector(7 downto 0);
    signal nc : unsigned(31 downto 0);

begin

    always_proc: process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' or activo = '0' then
                activo <= '0';
                pos <= (others => '0');
                ident <= (others => '0');
            elsif envia = '1' then
                activo <= '1';
                pos <= (others => '0');
                suma <= not (C_IP + unsigned(ident));
            end if;
            if pos = TOT - 1 then
                activo <= '0';
                ident <= ident + 1;
            else
                pos <= pos + 1;
            end if;
        end if;
    end process;

    always_mem: process(clk)
    begin
        if rising_edge(clk) then
            if escribe = '1' then
                mem(to_integer(dir)) <= dato;
            end if;
            leido  <= mem(to_integer(dir_lee));
            leido2 <= leido;
        end if;
    end process;

    always_octeto: process(k_cab, ident, suma)
    begin
        case k_cab is
            when "000" to "111":
                b_cab <= std_logic_vector(MAC_DST(47 - 8*k_cab downto 39 - 8*k_cab));
            when "100" to "111":
                b_cab <= std_logic_vector(MAC_SRC(95 - 8*k_cab downto 87 - 8*k_cab));
            when "110":
                b_cab <= X"08";
            when "111":
                b_cab <= X"00";    -- EtherType IPv4
            when "0000":
                b_cab <= X"45";
            when "0001":
                b_cab <= X"00";    -- versión, IHL, TOS
            when "0010":
                b_cab <= std_logic_vector(to_unsigned(LON_IP(7 downto 0), 8));
            when "0011":
                b_cab <= std_logic_vector(to_unsigned(LON_IP(15 downto 8), 8));
            when "0100":
                b_cab <= std_logic_vector(unsigned(ident)(15 downto 8));
            when "0101":
                b_cab <= std_logic_vector(unsigned(ident)(7 downto 0));
            when "0110":
                b_cab <= X"40";
            when "0111":
                b_cab <= X"00";    -- DF, sin fragmentos
            when "1000":
                b_cab <= std_logic_vector(to_unsigned(TTL, 8));
            when "1001":
                b_cab <= X"17";    -- UDP
            when "1010":
                b_cab <= std_logic_vector(unsigned(suma)(15 downto 8));
            when "1011":
                b_cab <= std_logic_vector(unsigned(suma)(7 downto 0));
            when "1100" to "1111":
                b_cab <= std_logic_vector(IP_SRC(239 - 8*k_cab downto 231 - 8*k_cab));
            when "1110" to "1111":
                b_cab <= std_logic_vector(IP_DST(271 - 8*k_cab downto 263 - 8*k_cab));
            when others:
                b_cab <= (others => '0');   -- suma UDP = 0
        end case;
    end process;

    always_tipo: process(pos, ident, suma)
    begin
        k_fcs <= pos - (CAB + LONG);
        if rst = '1' or activo = '0' then
            tipo <= NADA;
        elsif pos < 7 then
            tipo <= PRE;
        elsif pos = 7 then
            tipo <= SFD;
        elsif pos < CAB then
            tipo <= CABE;
        elsif pos < CAB + LONG then
            tipo <= CARGA;
        elsif pos < FIN then
            tipo <= FCS;
        else
            tipo <= NADA;
        end if;
    end process;

    always_carga: process(tipo, carga)
    begin
        b <= (others => '0');
        if tipo = CARGA then
            b <= carga;
        else
            b <= b_cab;
        end if;
    end process;

    crc32_inst: entity work.crc_paralelo
        generic map (
            WIDTH => 8,
            DEPTH => TOT - CAB
        )
        port map (
            clk     => clk,
            rst     => rst,
            inicio  => tipo = SFD,
            dato    => b,
            dato_val => tipo = CABE or tipo = CARGA,
            crc     => nc
        );

    always_txd: process(clk)
    begin
        if rising_edge(clk) then
            tx_en <= (tipo /= NADA);
            case tipo is
                when PRE =>
                    txd <= X"55";
                when SFD =>
                    txd <= X"D5";
                when FCS =>
                    txd <= std_logic_vector(nc(8*k_fcs + 7 downto 8*k_fcs));
                when NADA =>
                    txd <= (others => '0');
                when others =>
                    txd <= b;
            end case;
        end if;
    end process;

end Behavioral;
