library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity udp_tx is
    generic (
        LONG       : natural := 64;          -- bytes de carga (>= 18)
        AW         : natural := 6;           -- bits de dirección de la RAM
        REG_RAM    : natural := 1;           -- registro tras la BRAM (0 o 1)
        MAC_DST    : std_logic_vector(47 downto 0) := X"FFFF_FFFF_FFFF";
        MAC_SRC    : std_logic_vector(47 downto 0) := X"0200_0000_0030";
        IP_SRC     : std_logic_vector(31 downto 0) := X"C0A8_0A1E"; -- 192.168.10.30
        IP_DST     : std_logic_vector(31 downto 0) := X"C0A8_0A01"; -- 192.168.10.1
        PUERTO_SRC : natural := 30000;
        PUERTO_DST : natural := 30001;
        TTL        : natural := 64
    );
    port (
        clk       : in std_logic;
        rst       : in std_logic;
        escribe   : in std_logic;
        dir       : in unsigned(AW-1 downto 0);
        dato      : in std_logic_vector(7 downto 0);
        envia     : in std_logic;
        ocupado   : out std_logic;
        txd       : out std_logic_vector(7 downto 0);
        tx_en     : out std_logic
    );
end entity udp_tx;

architecture Behavioral of udp_tx is

    -- posiciones (en bytes) dentro de la trama
    constant CAB : natural := 8 + 42;                 -- preámbulo, SFD y cabeceras
    constant FIN : natural := CAB + LONG + 4;         -- primer byte después del FCS
    constant TOT : natural := FIN + 11;               -- + hueco (12 con el reposo)
    constant LON_IP : natural := 20 + 8 + LONG;
    constant LON_UDP : natural := 8 + LONG;

    -- suma en complemento a uno de las nueve palabras fijas de IPv4
    function pliega(s : unsigned(31 downto 0)) return unsigned is
        variable t : unsigned(32 downto 0);
    begin
        t := s(15 downto 0) + s(31 downto 16);
        return (t(15 downto 0) + t(16));
    end function pliega;

    constant SUMA_FIJA : unsigned(31 downto 0) := X"4500" + LON_IP + X"4000"
        + to_unsigned(TTL, 8) & "17" & IP_SRC(31 downto 16) & IP_SRC(15 downto 0)
        & IP_DST(31 downto 16) & IP_DST(15 downto 0);
    constant C_IP : unsigned(15 downto 0) := pliega(SUMA_FIJA);

    -- RAM de la carga: escritura y lectura síncronas (una BRAM); con REG_RAM
    -- hay un registro más a la salida y se lee un byte por delante
    signal mem : std_logic_vector(7 downto 0) := (others => '0');
    signal leido, leido2 : std_logic_vector(7 downto 0);
    signal dir_lee : unsigned(AW-1 downto 0);

    -- etapa A: contador de posición, identificación y suma de la cabecera
    signal activo : std_logic := '0';
    signal pos : unsigned(10 downto 0) := (others => '0');
    signal ident, suma : unsigned(15 downto 0) := (others => '0');

    -- byte de cabecera de cada posición (multiplexor de constantes)
    function octeto(k : natural; id : unsigned(15 downto 0); sm : unsigned(15 downto 0)) return std_logic_vector is
        variable o : std_logic_vector(7 downto 0);
    begin
        case k is
            when 0 to 5 => o := MAC_DST(47 - 8*k downto 40);
            when 6 to 11 => o := MAC_SRC(95 - 8*k downto 88);
            when 12 => o := X"08"; when 13 => o := X"00";    -- EtherType IPv4
            when 14 => o := X"45"; when 15 => o := X"00";    -- versión, IHL, TOS
            when 16 => o := std_logic_vector(to_unsigned(LON_IP(7 downto 0), 8));
            when 17 => o := std_logic_vector(to_unsigned(LON_IP(15 downto 8), 8));
            when 18 => o := std_logic_vector(id(15 downto 8));
            when 19 => o := std_logic_vector(id(7 downto 0));
            when 20 => o := X"40"; when 21 => o := X"00";    -- DF, sin fragmentos
            when 22 => o := std_logic_vector(to_unsigned(TTL, 8));
            when 23 => o := X"17";    -- UDP
            when 24 => o := std_logic_vector(sm(15 downto 8));
            when 25 => o := std_logic_vector(sm(7 downto 0));
            when 26 to 29 => o := IP_SRC(239 - 8*k downto 232);
            when 30 to 33 => o := IP_DST(271 - 8*k downto 264);
            when 34 => o := std_logic_vector(to_unsigned(PUERTO_SRC(7 downto 0), 8));
            when 35 => o := std_logic_vector(to_unsigned(PUERTO_SRC(15 downto 8), 8));
            when 36 => o := std_logic_vector(to_unsigned(PUERTO_DST(7 downto 0), 8));
            when 37 => o := std_logic_vector(to_unsigned(PUERTO_DST(15 downto 8), 8));
            when 38 => o := std_logic_vector(to_unsigned(LON_UDP(7 downto 0), 8));
            when 39 => o := std_logic_vector(to_unsigned(LON_UDP(15 downto 8), 8));
            when others => o := X"00";                   -- suma UDP = 0
        end case;
        return o;
    end function octeto;

    -- etapa B: qué byte toca (la RAM lee a la vez)
    constant PRE : natural := 0; SFD : natural := 1; CABE : natural := 2; CARGA : natural := 3; FCS : natural := 4; NADA : natural := 5;
    signal tipo : unsigned(2 downto 0);
    signal k_fcs, k_cab : unsigned(5 downto 0);

begin

    -- byte de cabecera de cada posición (multiplexor de constantes)
    process(clk) begin
        if rising_edge(clk) then
            leido <= mem(to_integer(dir_lee));
            k_cab <= pos - 8;
            if (rst or not activo) then tipo <= to_unsigned(NADA, 3);
            elsif (pos < 7) then tipo <= to_unsigned(PRE, 3);
            elsif (pos = 7) then tipo <= to_unsigned(SFD, 3);
            elsif (pos < CAB) then tipo <= to_unsigned(CABE, 3);
            elsif (pos < CAB + LONG) then tipo <= to_unsigned(CARGA, 3);
            elsif (pos < FIN) then tipo <= to_unsigned(FCS, 3);
            else tipo <= to_unsigned(NADA, 3);
            end if;
        end if;
    end process;

    -- etapa B: qué byte toca (la RAM lee a la vez)
    k_fcs <= pos - (CAB + LONG);

    -- etapa C: byte de salida y CRC-32 (8 bits por ciclo, hdl/29c-crc) de
    -- todo lo que va entre el SFD y el FCS; nc ya sale complementado
    process(clk) begin
        if rising_edge(clk) then
            tx_en <= '1' when tipo /= to_unsigned(NADA, 3) else '0';
            case tipo is
                when to_unsigned(PRE, 3) => txd <= X"55";
                when to_unsigned(SFD, 3) => txd <= X"D5";
                when to_unsigned(FCS, 3) => 
                    k_fcs <= pos - (CAB + LONG);
                    txd <= std_logic_vector(resize(unsigned(not nc(8*k_fcs + 7 downto 8*k_fcs)), 8));
                when to_unsigned(NADA, 3) => txd <= X"00";
                when others => 
                    k_cab <= pos - 8;
                    txd <= octeto(to_integer(k_cab), ident, suma);
            end case;
        end if;
    end process;

end architecture Behavioral;
