library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity udp_tx is
    Generic (
        LONG       : integer := 64;          -- bytes de carga (>= 18)
        AW         : integer := 6;           -- bits de dirección de la RAM
        REG_RAM    : integer := 1;           -- registro tras la BRAM (0 o 1)
        MAC_DST    : std_logic_vector(47 downto 0) := X"FFFF_FFFF_FFFF";
        MAC_SRC    : std_logic_vector(47 downto 0) := X"0200_0000_0030";
        IP_SRC     : std_logic_vector(31 downto 0) := X"C0A8_0A1E"; -- 192.168.10.30
        IP_DST     : std_logic_vector(31 downto 0) := X"C0A8_0A01"; -- 192.168.10.1
        PUERTO_SRC : integer range 0 to 65535 := 30000;
        PUERTO_DST : integer range 0 to 65535 := 30001;
        TTL        : integer range 0 to 255 := 64
    );
    Port (
        clk      : in STD_LOGIC;          -- reloj
        rst      : in STD_LOGIC;          -- reset síncrono
        escribe  : in STD_LOGIC;          -- puerto de escritura de la carga
        dir      : in STD_LOGIC_VECTOR(AW-1 downto 0);   -- dirección de la RAM
        dato     : in STD_LOGIC_VECTOR(7 downto 0);   -- byte a escribir en la RAM
        envia    : in STD_LOGIC;          -- pulso: empieza una trama
        ocupado  : out STD_LOGIC;         -- trama o hueco en curso
        txd      : out STD_LOGIC_VECTOR(7 downto 0);   -- GMII
        tx_en    : out STD_LOGIC           -- señal de transmisión
    );
end udp_tx;

architecture Behavioral of udp_tx is

    -- posiciones (en bytes) dentro de la trama
    constant CAB : integer := 8 + 42;                 -- preámbulo, SFD y cabeceras
    constant FIN : integer := CAB + LONG + 4;         -- primer byte después del FCS
    constant TOT : integer := FIN + 11;               -- + hueco (12 con el reposo)
    constant LON_IP : integer := 20 + 8 + LONG;
    constant LON_UDP : integer := 8 + LONG;

    function pliega(s : in STD_LOGIC_VECTOR(31 downto 0)) return STD_LOGIC_VECTOR is
        variable t : STD_LOGIC_VECTOR(31 downto 0);
    begin
        t := s(15 downto 0) + s(31 downto 16);
        return (t(15 downto 0) + t(16)) & X"0000";
    end function;

    constant SUMA_FIJA : STD_LOGIC_VECTOR(31 downto 0) := X"4500" & LON_IP(23 downto 16) &
        TTL & 17 & IP_SRC(31 downto 16) & IP_SRC(15 downto 0) &
        IP_DST(31 downto 16) & IP_DST(15 downto 0);
    constant C_IP : STD_LOGIC_VECTOR(15 downto 0) := pliega(SUMA_FIJA);

    -- RAM de la carga: escritura y lectura síncronas (una BRAM); con REG_RAM
    -- hay un registro más a la salida y se lee un byte por delante
    type mem_type is array(0 to 2**AW-1) of STD_LOGIC_VECTOR(7 downto 0);
    signal mem : mem_type;
    signal leido, leido2 : STD_LOGIC_VECTOR(7 downto 0);

begin

    -- RAM de la carga
    process(clk)
    begin
        if rising_edge(clk) then
            if escribe = '1' then
                mem(to_integer(unsigned(dir))) <= dato;
            end if;
            leido  <= mem(to_integer(unsigned(pos-8)));
            leido2 <= leido;
        end if;
    end process;

    -- etapa A: contador de posición, identificación y suma de la cabecera
    signal activo : STD_LOGIC := '0';
    signal pos    : integer range 0 to TOT-1 := 0;
    signal ident  : integer range 0 to 65535 := 0;
    signal suma   : STD_LOGIC_VECTOR(15 downto 0) := X"0000";

begin

    -- contador de posición, identificación y suma de la cabecera
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                activo <= '0';
                pos    <= 0;
                ident  <= 0;
            elsif not activo then
                if envia = '1' then
                    activo <= '1';
                    pos    <= 0;
                    suma   <= X"FFFF";
                end if;
            elsif pos = TOT-1 then
                activo <= '0';
                ident  <= ident + 1;
            else
                pos <= pos + 1;
            end if;
        end if;
    end process;

    -- ocupado: trama o hueco en curso
    occupado <= activo;

    -- byte de cabecera de cada posición (multiplexor de constantes)
    function octeto(k : in integer; id, sm : in STD_LOGIC_VECTOR(15 downto 0)) return STD_LOGIC_VECTOR is
        variable r : STD_LOGIC_VECTOR(7 downto 0);
    begin
        case k is
            when 0 | 1 | 2 | 3 | 4 | 5 =>
                r := MAC_DST(47-8*k-:8);
            when 6 | 7 | 8 | 9 | 10 | 11 =>
                r := MAC_SRC(95-8*k-:8);
            when 12 => r := X"08";    -- EtherType IPv4
            when 13 => r := X"00";    -- versión, IHL, TOS
            when 14 => r := LON_IP(15 downto 8); 17 => r := LON_IP(7 downto 0);
            when 18 => r := id(15 downto 8); 19 => r := id(7 downto 0);
            when 20 => r := X"40";    -- DF, sin fragmentos
            when 21 => r := X"00";    -- TTL
            when 22 => r := X"17";    -- UDP
            when 23 => r := sm(15 downto 8); 25 => r := sm(7 downto 0);
            when 26 | 27 | 28 | 29 =>
                r := IP_SRC(239-8*k-:8);
            when 30 | 31 | 32 | 33 =>
                r := IP_DST(271-8*k-:8);
            when 34 => r := PUERTO_SRC(15 downto 8); 35 => r := PUERTO_SRC(7 downto 0);
            when 36 => r := PUERTO_DST(15 downto 8); 37 => r := PUERTO_DST(7 downto 0);
            when 38 => r := LON_UDP(15 downto 8); 39 => r := LON_UDP(7 downto 0);
            when others => r := X"00";   -- suma UDP = 0
        end case;
        return r;
    end function;

    -- etapa B: qué byte toca (la RAM lee a la vez)
    signal tipo : integer range 0 to 5 := 0;
    signal b_cab : STD_LOGIC_VECTOR(7 downto 0) := X"00";
    signal k_fcs : integer range 0 to 1 := 0;

begin

    -- qué byte toca (la RAM lee a la vez)
    process(clk)
    begin
        if rising_edge(clk) then
            b_cab <= octeto(to_integer(unsigned(pos-8)), ident, suma);
            k_fcs <= pos - (CAB + LONG);
            if rst = '1' or not activo then
                tipo <= 5;   -- NADA
            elsif pos < 7 then
                tipo <= 0;   -- PRE
            elsif pos = 7 then
                tipo <= 1;   -- SFD
            elsif pos < CAB then
                tipo <= 2;   -- CABE
            elsif pos < CAB + LONG then
                tipo <= 3;   -- CARGA
            elsif pos < FIN then
                tipo <= 4;   -- FCS
            else
                tipo <= 5;   -- NADA
            end if;
        end if;
    end process;

    -- etapa C: byte de salida y CRC-32 (8 bits por ciclo, hdl/29c-crc) de
    -- todo lo que va entre el SFD y el FCS; nc ya sale complementado
    signal carga : STD_LOGIC_VECTOR(7 downto 0) := X"00";
    signal nc : STD_LOGIC_VECTOR(31 downto 0) := X"00000000";

begin

    -- byte de salida y CRC-32 (8 bits por ciclo, hdl/29c-crc)
    process(clk)
    begin
        if rising_edge(clk) then
            tx_en <= '1' when tipo /= 5 else '0';
            case tipo is
                when 0 => txd <= X"55";
                when 1 => txd <= X"D5";
                when 4 => txd <= nc(8*k_fcs+7 downto k_fcs*8);
                when others => txd <= b_cab;
            end case;
        end if;
    end process;

end Behavioral;
