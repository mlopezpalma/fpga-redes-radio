library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity udp_tx is
    generic (
        LONG       : natural := 64;         -- bytes de carga (>= 18)
        AW         : natural := 6;          -- bits de dirección de la RAM
        REG_RAM    : natural := 1;          -- registro tras la BRAM (0 o 1)
        MAC_DST    : std_logic_vector(47 downto 0) := X"FFFF_FFFF_FFFF";
        MAC_SRC    : std_logic_vector(47 downto 0) := X"0200_0000_0030";
        IP_SRC     : std_logic_vector(31 downto 0) := X"C0A8_0A1E"; -- 192.168.10.30
        IP_DST     : std_logic_vector(31 downto 0) := X"C0A8_0A01"; -- 192.168.10.1
        PUERTO_SRC : std_logic_vector(15 downto 0) := X"3000";
        PUERTO_DST : std_logic_vector(15 downto 0) := X"3001";
        TTL        : natural := 64
    );
    port (
        clk   : in  std_logic;
        rst   : in  std_logic;
        escribe : in  std_logic;     -- puerto de escritura de la carga
        dir   : in  unsigned(AW-1 downto 0);
        dato  : in  std_logic_vector(7 downto 0);
        envia : in  std_logic;       -- pulso: empieza una trama
        ocupado : out std_logic;     -- trama o hueco en curso
        txd   : out std_logic_vector(7 downto 0); -- GMII
        tx_en : out std_logic
    );
end entity udp_tx;

architecture behavioral of udp_tx is

    constant CAB : natural := 8 + 42;                 -- preámbulo, SFD y cabeceras
    constant FIN : natural := CAB + LONG + 4;         -- primer byte después del FCS
    constant TOT : natural := FIN + 11;               -- + hueco (12 con el reposo)
    constant LON_IP : natural := 20 + 8 + LONG;
    constant LON_UDP : natural := 8 + LONG;

    function pliega(s : unsigned(31 downto 0)) return unsigned is
        variable t : unsigned(31 downto 0);
    begin
        t := s(15 downto 0) + s(31 downto 16);
        return (t(15 downto 0) + t(16));
    end function pliega;

    constant SUMA_FIJA : unsigned(31 downto 0) := X"4500" + LON_IP + X"4000"
        + to_unsigned(TTL, 8) & "17" & IP_SRC(31 downto 16) & IP_SRC(15 downto 0)
        & IP_DST(31 downto 16) & IP_DST(15 downto 0);
    constant C_IP : unsigned(15 downto 0) := pliega(SUMA_FIJA);

    type mem_type is array (0 to (2**AW)-1) of std_logic_vector(7 downto 0);
    signal mem : mem_type;
    signal leido, leido2 : std_logic_vector(7 downto 0);
    signal dir_lee : unsigned(AW-1 downto 0);

    signal activo, pos, ident, suma : integer range 0 to TOT := 0;
    signal s17 : unsigned(16 downto 0) := C_IP + to_unsigned(ident, 16);
    signal b_cab : std_logic_vector(7 downto 0);
    signal k_fcs, k_cab : integer range 0 to 5 := 0;

    function octeto(k : integer; id : unsigned(15 downto 0); sm : unsigned(15 downto 0)) return std_logic_vector is
        variable o : std_logic_vector(7 downto 0);
    begin
        case k is
            when 0 to 5 => o := MAC_DST(47 - 8*k downto 40);
            when 6 to 11 => o := MAC_SRC(95 - 8*k downto 88);
            when 12 => o := "00000010"; -- 8'h08
            when 13 => o := "00000000"; -- 8'h00
            when 14 => o := "01000001"; -- 8'h45
            when 15 => o := "00000000"; -- 8'h00
            when 16 => o := std_logic_vector(SUMA_FIJA(31 downto 24));
            when 17 => o := std_logic_vector(SUMA_FIJA(23 downto 16));
            when 18 => o := std_logic_vector(id(15 downto 8));
            when 19 => o := std_logic_vector(id(7 downto 0));
            when 20 => o := "00000100"; -- 8'h40
            when 21 => o := "00000000"; -- 8'h00
            when 22 => o := std_logic_vector(to_unsigned(TTL, 8));
            when 23 => o := "00000111"; -- 8'd17
            when 24 => o := std_logic_vector(sm(15 downto 8));
            when 25 => o := std_logic_vector(sm(7 downto 0));
            when 26 to 29 => o := IP_SRC(239 - 8*k downto 232);
            when 30 to 33 => o := IP_DST(271 - 8*k downto 264);
            when 34 => o := std_logic_vector(to_unsigned(PUERTO_SRC(15 downto 8), 8));
            when 35 => o := std_logic_vector(to_unsigned(PUERTO_SRC(7 downto 0), 8));
            when 36 => o := std_logic_vector(to_unsigned(PUERTO_DST(15 downto 8), 8));
            when 37 => o := std_logic_vector(to_unsigned(PUERTO_DST(7 downto 0), 8));
            when 38 => o := std_logic_vector(SUMA_FIJA(24 downto 16));
            when 39 => o := std_logic_vector(SUMA_FIJA(15 downto 8));
            when others => o := "00000000"; -- suma UDP = 0
        end case;
        return o;
    end function octeto;

    signal tipo : integer range 0 to 5 := 0;
    signal b : std_logic_vector(7 downto 0);
    signal nc : unsigned(31 downto 0);

begin

    -- RAM de la carga: escritura y lectura síncronas (una BRAM); con REG_RAM
    -- hay un registro más a la salida y se lee un byte por delante
    process(clk)
    begin
        if rising_edge(clk) then
            if escribe = '1' then
                mem(to_integer(dir)) <= dato;
            end if;
            leido  <= mem(to_integer(dir_lee));
            leido2 <= leido;
        end if;
    end process;

    -- etapa A: contador de posición, identificación y suma de la cabecera
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' or activo = '0' then
                activo <= '0';
                pos    <= 0;
                ident  <= 0;
            else
                if envia = '1' then
                    activo <= '1';
                    pos    <= 0;
                    suma   <= not(s17(15) + s17(16));
                elsif pos = TOT - 1 then
                    activo <= '0';
                    ident  <= ident + 1;
                else
                    pos <= pos + 1;
                end if;
            end if;
        end if;
    end process;

    -- byte de cabecera de cada posición (multiplexor de constantes)
    b_cab <= octeto(k_cab, to_unsigned(ident, 16), suma);

    k_fcs <= pos - (CAB + LONG);
    k_cab <= pos - 8;
    tipo  <= NADA when rst = '1' or activo = '0' else
             PRE   when pos < 7 else
             SFD   when pos = 7 else
             CABE  when pos < CAB else
             CARGA when pos < CAB + LONG else
             FCS   when pos < FIN else
             NADA;

    -- etapa B: qué byte toca (la RAM lee a la vez)
    b <= (tipo = CARGA) ? leido2 : b_cab;
    nc <= 0; -- No se utiliza el CRC en este ejemplo

    -- etapa C: byte de salida y CRC-32 (8 bits por ciclo, hdl/29c-crc) de
    -- todo lo que va entre el SFD y el FCS; nc ya sale complementado
    tx_en <= (tipo /= NADA);
    with tipo select
        txd <= "10101010" when PRE,
               "11010101" when SFD,
               std_logic_vector(nc(8*k_fcs + 7 downto 8*k_fcs)) when FCS,
               "00000000" when NADA,
               b            when others;

end architecture behavioral;
