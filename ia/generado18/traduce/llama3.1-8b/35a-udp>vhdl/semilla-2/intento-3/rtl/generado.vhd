library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity udp_tx is
    Generic (
        LONG : natural := 64;          -- bytes de carga (>= 18)
        AW   : natural := 6;           -- bits de dirección de la RAM
        REG_RAM : boolean := true;      -- registro tras la BRAM (0 o 1)
        MAC_DST : std_logic_vector(47 downto 0) := x"FFFF_FFFF_FFFF";
        MAC_SRC : std_logic_vector(47 downto 0) := x"0200_0000_0030";
        IP_SRC : std_logic_vector(31 downto 0) := x"C0A8_0A1E"; -- 192.168.10.30
        IP_DST : std_logic_vector(31 downto 0) := x"C0A8_0A01"; -- 192.168.10.1
        PUERTO_SRC : natural range 0 to 65535 := 30000;
        PUERTO_DST : natural range 0 to 65535 := 30001;
        TTL         : natural range 0 to 255 := 64
    );
    Port (
        clk      : in std_logic;
        rst      : in std_logic;
        escribe  : in std_logic;     -- puerto de escritura de la carga
        dir      : in std_logic_vector(AW-1 downto 0);
        dato     : in std_logic_vector(7 downto 0);
        envia    : in std_logic;     -- pulso: empieza una trama
        ocupado  : out std_logic;     -- trama o hueco en curso
        txd      : out std_logic_vector(7 downto 0);  -- GMII
        tx_en    : out std_logic
    );
end udp_tx;

architecture Behavioral of udp_tx is

    constant CAB : natural := 8 + 42;                 -- preámbulo, SFD y cabeceras
    constant FIN : natural := CAB + LONG + 4;         -- primer byte después del FCS
    constant TOT : natural := FIN + 11;               -- + hueco (12 con el reposo)
    constant LON_IP : natural := 20 + 8 + LONG;
    constant LON_UDP : natural := 8 + LONG;

    function pliega(s : std_logic_vector(31 downto 0)) return std_logic_vector is
        variable t : std_logic_vector(31 downto 0);
    begin
        t := s(15 downto 0) + s(31 downto 16);
        return (t(15 downto 0) + t(16)) & x"0000";
    end function;

    constant SUMA_FIJA : std_logic_vector(31 downto 0) := 
        x"4500" + LON_IP(15 downto 8) & LON_IP(7 downto 0) &
        (TTL & "17") & IP_SRC(31 downto 16) & IP_SRC(15 downto 0) &
        IP_DST(31 downto 16) & IP_DST(15 downto 0);
    constant C_IP : std_logic_vector(15 downto 0) := pliega(SUMA_FIJA);

    type mem_type is array(natural range 0 to (1<<AW)-1) of std_logic_vector(7 downto 0);
    signal mem : mem_type;
    signal leido, leido2 : std_logic_vector(7 downto 0);
    signal dir_lee : std_logic_vector(AW-1 downto 0);

begin

    -- RAM de la carga: escritura y lectura síncronas (una BRAM); con REG_RAM
    -- hay un registro más a la salida y se lee un byte por delante
    process(clk)
    begin
        if rising_edge(clk) then
            if escribe = '1' then
                mem(dir) <= dato;
            end if;
            leido  <= mem(dir_lee);
            leido2 <= leido;
        end if;
    end process

    -- etapa A: contador de posición, identificación y suma de la cabecera
    signal activo : std_logic := '0';
    signal pos : natural range 0 to TOT-1 := 0;
    signal ident, suma : std_logic_vector(15 downto 0) := (others => '0');
    signal s17 : std_logic_vector(16 downto 0);

begin

    -- suma incremental
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                activo <= '0';
                pos    <= 0;
                ident  <= (others => '0');
            elsif not activo then
                if envia = '1' then
                    activo <= '1';
                    pos    <= 0;
                    suma   <= -(s17(15 downto 0) + s17(16));
                end if;
            elsif pos = TOT - 1 then
                activo <= '0';
                ident  <= ident + '1';
            else
                pos <= pos + 1;
            end if;
        end if;
    end process

    -- suma en complemento a uno de las nueve palabras fijas de IPv4
    s17 <= C_IP & (ident(15 downto 0) + suma);

    -- ocupado
    occupado <= activo;

    -- dirección para leer de la RAM
    dir_lee <= pos - CAB + REG_RAM;

    -- byte de cabecera de cada posición (multiplexor de constantes)
    function octeto(k : natural; id, sm : std_logic_vector(15 downto 0)) return std_logic_vector is
        variable res : std_logic_vector(7 downto 0);
    begin
        case k is
            when 0 to 5 =>
                res := MAC_DST((47 - 8*k) downto (47-8*k-7));
            when 6 to 11 =>
                res := MAC_SRC((95 - 8*k) downto (95-8*k-7));
            when 12 => res := x"08";    -- EtherType IPv4
            when 13 => res := x"00";    -- versión, IHL, TOS
            when 14 => res := LON_IP(15 downto 8);  -- versión, IHL, TOS
            when 15 => res := LON_IP(7 downto 0);
            when 16 => res := id(15 downto 8);  -- identificador
            when 17 => res := id(7 downto 0);
            when 18 => res := x"40";    -- DF, sin fragmentos
            when 19 => res := x"00";
            when 20 => res := TTL;      -- tiempo de vida
            when 21 => res := "17";     -- UDP
            when 22 => res := sm(15 downto 8);  -- suma UDP
            when 23 => res := sm(7 downto 0);
            when 24 to 27 =>
                res := IP_SRC((239 - 8*k) downto (239-8*k-7));
            when 28 to 31 =>
                res := IP_DST((271 - 8*k) downto (271-8*k-7));
            when 32 => res := PUERTO_SRC(15 downto 8); -- puerto fuente
            when 33 => res := PUERTO_SRC(7 downto 0);
            when 34 => res := PUERTO_DST(15 downto 8); -- puerto destino
            when 35 => res := PUERTO_DST(7 downto 0);
            when 36 => res := LON_UDP(15 downto 8);   -- longitud UDP
            when 37 => res := LON_UDP(7 downto 0);
            when others => res := x"00";                -- suma UDP = 0
        end case;
        return res;
    end function;

    -- byte a enviar
    signal b_cab : std_logic_vector(7 downto 0) := (others => '0');
    signal k_fcs : natural range 0 to 1 := 0;

begin

    -- etapa B: qué byte toca (la RAM lee a la vez)
    process(clk)
    begin
        if rising_edge(clk) then
            b_cab <= octeto(pos - CAB, ident, suma);
            k_fcs <= pos - (CAB + LONG);
            if rst = '1' or not activo then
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
        end if;
    end process

    -- tipo de byte a enviar
    signal tipo : natural range 0 to 5 := 0;

begin

    -- etapa C: byte de salida y CRC-32 (8 bits por ciclo, hdl/29c-crc) de
    -- todo lo que va entre el SFD y el FCS; nc ya sale complementado
    signal carga : std_logic_vector(7 downto 0) := (others => '0');
    signal nc    : std_logic_vector(31 downto 0);

begin

    -- byte a enviar
    process(clk)
    begin
        if rising_edge(clk) then
            tx_en <= (tipo /= NADA);
            case tipo is
                when PRE =>
                    txd <= x"55";
                when SFD =>
                    txd <= x"D5";
                when FCS =>
                    txd <= nc(8*k_fcs + 7 downto k_fcs*8);
                when others =>
                    txd <= b_cab;
            end case;
        end if;
    end process

end Behavioral;
