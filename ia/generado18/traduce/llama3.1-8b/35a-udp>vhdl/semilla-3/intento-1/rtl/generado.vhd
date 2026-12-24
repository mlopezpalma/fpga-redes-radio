library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity udp_tx is
    Generic (
        LONG       : natural := 64;          -- bytes de carga (>= 18)
        AW         : natural := 6;           -- bits de dirección de la RAM
        REG_RAM    : natural := 1;           -- registro tras la BRAM (0 o 1)
        MAC_DST    : std_logic_vector(47 downto 0) := X"FFFF_FFFF_FFFF";
        MAC_SRC    : std_logic_vector(47 downto 0) := X"0200_0000_0030";
        IP_SRC     : std_logic_vector(31 downto 0) := X"C0A8_0A1E"; -- 192.168.10.30
        IP_DST     : std_logic_vector(31 downto 0) := X"C0A8_0A01"; -- 192.168.10.1
        PUERTO_SRC : natural range 0 to 65535 := 30000;
        PUERTO_DST : natural range 0 to 65535 := 30001;
        TTL        : natural range 0 to 255 := 64
    );
    Port (
        clk      : in  STD_LOGIC;          -- reloj
        rst      : in  STD_LOGIC;          -- reset síncrono
        escribe  : in  STD_LOGIC;          -- puerto de escritura de la carga
        dir      : in  std_logic_vector(AW-1 downto 0); -- dirección en la RAM
        dato     : in  std_logic_vector(7 downto 0); -- byte a escribir
        envia    : in  STD_LOGIC;          -- pulso: empieza una trama
        ocupado  : out STD_LOGIC;         -- trama o hueco en curso
        txd      : out std_logic_vector(7 downto 0); -- GMII
        tx_en    : out STD_LOGIC           -- señal de activación del transmisor
    );
end udp_tx;

architecture Behavioral of udp_tx is

    constant CAB : natural := 8 + 42;         -- preámbulo, SFD y cabeceras
    constant FIN : natural := CAB + LONG + 4; -- primer byte después del FCS
    constant TOT : natural := FIN + 11;       -- + hueco (12 con el reposo)
    constant LON_IP : natural := 20 + 8 + LONG;
    constant LON_UDP : natural := 8 + LONG;

    function pliega(s : std_logic_vector(31 downto 0)) return std_logic_vector is
        variable t : std_logic_vector(31 downto 0);
    begin
        t := s(15 downto 0) + s(31 downto 16);
        return (t(15 downto 0) + t(16)) & "00";
    end function;

    constant SUMA_FIJA : std_logic_vector(31 downto 0) := X"4500" & LON_IP(23 downto 16) &
                                                            ((TTL & "17") & IP_SRC(23 downto 16) &
                                                             (IP_SRC(15 downto 0))) &
                                                            (IP_DST(23 downto 16) &
                                                             (IP_DST(15 downto 0)));
    constant C_IP : std_logic_vector(15 downto 0) := pliega(SUMA_FIJA);

begin

    -- RAM de la carga: escritura y lectura síncronas
    signal mem : std_logic_vector(7 downto 0)(2**AW-1 downto 0);
    signal leido, leido2 : std_logic_vector(7 downto 0);
    signal dir_lee : std_logic_vector(AW-1 downto 0);

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if escribe then
                mem(dir) <= dato;
            end if;

            leido <= mem(dir_lee);
            leido2 <= leido;
        end if;
    end process;

    -- etapa A: contador de posición, identificación y suma de la cabecera
    signal activo : STD_LOGIC;
    signal pos : natural range 0 to TOT-1;
    signal ident, suma : std_logic_vector(15 downto 0);
    signal s17 : std_logic_vector(16 downto 0);

begin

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
                    suma   <= (not s17(15 downto 0) + s17(16));
                end if;
            elsif pos = TOT-1 then
                activo <= '0';
                ident  <= ident or '1';
            else
                pos <= pos+1;
            end if;
        end if;
    end process;

    ocupado <= activo;
    dir_lee <= std_logic_vector(pos - CAB + REG_RAM);

    -- byte de cabecera de cada posición (multiplexor de constantes)
    function octeto(k : natural; id, sm : std_logic_vector(15 downto 0)) return std_logic_vector is
        variable b : std_logic_vector(7 downto 0);
    begin

        case k is
            when 0 | 1 | 2 | 3 | 4 | 5 =>
                b := MAC_DST(47-8*k-:8);

            when 6 | 7 | 8 | 9 | 10 | 11 =>
                b := MAC_SRC(95-8*k-:8);

            when 12 =>
                b := X"08";

            when 13 =>
                b := X"00";

            when 14 =>
                b := X"45";

            when 15 =>
                b := X"00";

            when 16 =>
                b := LON_IP(23 downto 16);

            when 17 =>
                b := LON_IP(7 downto 0);

            when 18 =>
                b := id(15 downto 8);

            when 19 =>
                b := id(7 downto 0);

            when 20 =>
                b := X"40";

            when 21 =>
                b := X"00";

            when 22 =>
                b := TTL;

            when 23 =>
                b := X"17";

            when 24 =>
                b := sm(15 downto 8);

            when 25 =>
                b := sm(7 downto 0);

            when 26 | 27 | 28 | 29 =>
                b := IP_SRC(239-8*k-:8);

            when 30 | 31 | 32 | 33 =>
                b := IP_DST(271-8*k-:8);

            when 34 =>
                b := std_logic_vector(PUERTO_SRC(15 downto 0));

            when 35 =>
                b := std_logic_vector(PUERTO_SRC(7 downto 0));

            when 36 =>
                b := std_logic_vector(PUERTO_DST(15 downto 0));

            when 37 =>
                b := std_logic_vector(PUERTO_DST(7 downto 0));

            when 38 =>
                b := LON_UDP(23 downto 16);

            when 39 =>
                b := LON_UDP(7 downto 0);

            when others =>
                b := X"00";
        end case;

        return b;
    end function;

    -- etapa B: qué byte toca (la RAM lee a la vez)
    signal tipo : natural range 0 to 5;
    signal k_cab, k_fcs : natural range 0 to 7;
    signal b_cab : std_logic_vector(7 downto 0);

begin

    process(clk)
    begin
        if rising_edge(clk) then
            b_cab <= octeto(k_cab, ident, suma);
            k_fcs <= pos - (CAB + LONG);

            if rst = '1' or not activo then
                tipo <= 5;
            elsif pos < 7 then
                tipo <= 0;
            elsif pos = 7 then
                tipo <= 1;
            elsif pos < CAB then
                tipo <= 2;
            elsif pos < CAB + LONG then
                tipo <= 3;
            elsif pos < FIN then
                tipo <= 4;
            else
                tipo <= 5;
            end if;
        end if;
    end process;

    -- etapa C: byte de salida y CRC-32 (8 bits por ciclo)
    signal nc : std_logic_vector(31 downto 0);

begin

    crc_paralelo_inst : entity work.crc_paralelo
    port map (
        clk => clk,
        rst => rst,
        inicio => tipo = 1,
        dato => b_cab,
        dato_val => (tipo = 2 or tipo = 3),
        crc => nc,
        residuo_ok => open
    );

    process(clk)
    begin
        if rising_edge(clk) then
            tx_en <= not(tipo = 5);

            case tipo is
                when 0 =>
                    txd <= X"55";

                when 1 =>
                    txd <= X"D5";

                when 4 =>
                    txd <= nc(8*k_fcs+7 downto k_fcs*8);

                when others =>
                    txd <= b_cab;
            end case;
        end if;
    end process;

end Behavioral;

library IEEE;
use IEEE.STD_LOGIC;

entity crc_paralelo is
    Port (
        clk : in  STD_LOGIC;          -- reloj
        rst : in  STD_LOGIC;          -- reset síncrono
        inicio : in  STD_LOGIC;       -- señal de inicio del CRC
        dato   : in  std_logic_vector(7 downto 0); -- byte a procesar
        dato_val : in  STD_LOGIC;     -- si el byte es un valor de datos (no FCS)
        crc    : out std_logic_vector(31 downto 0); -- resultado del CRC
        residuo_ok : out STD_LOGIC       -- si el resto de la división es cero
    );
end crc_paralelo;

architecture Behavioral of crc_paralelo is

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                crc <= (others => '0');
                residuo_ok <= '0';
            elsif inicio = '1' then
                crc <= X"00000000";
                residuo_ok <= '0';
            else
                -- proceso del CRC-32 en paralelo
                -- ...
            end if;
        end if;
    end process;

end Behavioral;
