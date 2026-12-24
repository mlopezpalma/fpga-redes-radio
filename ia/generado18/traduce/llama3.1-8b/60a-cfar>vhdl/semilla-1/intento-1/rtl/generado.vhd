library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity cfar is
    Generic (
        N      : natural := 128;   -- bins
        WP     : natural := 35;    -- bits de la potencia
        H      : natural := 4;     -- referencias a cada lado
        G      : natural := 2;     -- guardas a cada lado
        FT     : natural := 8;     -- umbral t = TQ / 2^FT
        WT     : natural := 12;    -- bits de la potencia del umbral
        TQ     : natural := 87;    -- valor del umbral
        KMIN   : natural := 1;     -- bins que se deciden
        KMAX   : natural := 63;    -- bins que se deciden
        CB     : natural := 4;     -- bins por canal
        C      : natural := 15     -- canales
    );
    Port (
        clk      : in  STD_LOGIC;
        rst      : in  STD_LOGIC;
        ent_val  : in  STD_LOGIC;
        ent_k    : in  std_logic_vector(ceil_log2(N)-1 downto 0);
        ent_pot  : in  std_logic_vector(WP-1 downto 0);
        det_val  : out STD_LOGIC;
        det_k    : out std_logic_vector(ceil_log2(N)-1 downto 0);
        det      : out STD_LOGIC;
        ocu_val  : out STD_LOGIC;
        ocu_mask : out std_logic_vector(C-1 downto 0);
        ocupado  : out STD_LOGIC
    );
end cfar;

architecture Behavioral of cfar is

    -- ---- memoria del espectro (escritura del flujo, lectura síncrona: BRAM)
    type mem_type is array (natural range <>) of std_logic_vector(WP-1 downto 0);
    signal mem : mem_type(0 to N-1);

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if ent_val = '1' then
                mem(to_integer(unsigned(ent_k))) <= ent_pot;
            end if;
        end if;
    end process;

    -- ---- etapa 0: bin k, lectura s (0: la celda; 1..H: izquierda; H+1..2H: derecha)
    signal k       : std_logic_vector(ceil_log2(N)-1 downto 0);
    signal dir     : std_logic_vector(ceil_log2(N)-1 downto 0);
    signal s       : std_logic_vector(ceil_log2(2*H+1)-1 downto 0);
    signal v0      : STD_LOGIC;
    signal pri0    : STD_LOGIC;
    signal ult0    : STD_LOGIC;
    signal k0      : std_logic_vector(ceil_log2(N)-1 downto 0);

begin

    process(clk)
    begin
        if rising_edge(clk) then
            v0 <= '0';
            if rst = '1' then
                ocupado <= '0';
            elsif not ocupado then
                if ent_val = '1' and to_integer(unsigned(ent_k)) = N-1 then
                    ocupado <= '1';  k <= KMIN;  s <= (others => '0');
                end if;
            else
                v0   <= '1';
                dir  <= (s(ceil_log2(2*H+1)-1 downto ceil_log2(H)+1) = '0') ? k : 
                        ((s(ceil_log2(2*H+1)-1 downto ceil_log2(H)+1) <= H) ? (k - G(ceil_log2(N)-1 downto 0) - s) :
                         (k + G(ceil_log2(N)-1 downto 0) + ((s'range' high - H(ceil_log2(2*H+1)-1 downto 0)) - 1)));
                pri0 <= (s(ceil_log2(2*H+1)-1 downto ceil_log2(H)+1) = '0');
                ult0 <= (s(ceil_log2(2*H+1)-1 downto ceil_log2(H)+1) = 2*H);
                k0   <= k;
                if s(ceil_log2(2*H+1)-1 downto ceil_log2(H)+1) = 2*H then
                    s <= (others => '0');
                    if to_integer(unsigned(k)) = KMAX then
                        ocupado <= '0';
                    else
                        k <= k + '1';
                    end if;
                else
                    s <= s + '1';
                end if;
            end if;
        end if;
    end process;

    -- ---- etapa 1: lectura
    signal q : std_logic_vector(WP-1 downto 0);
    signal v1      : STD_LOGIC;
    signal pri1    : STD_LOGIC;
    signal ult1    : STD_LOGIC;
    signal k1      : std_logic_vector(ceil_log2(N)-1 downto 0);

begin

    process(clk)
    begin
        if rising_edge(clk) then
            q <= mem(to_integer(unsigned(dir)));
            v1 <= v0 and not rst;  pri1 <= pri0;  ult1 <= ult0;  k1 <= k0;
        end if;
    end process;

    -- ---- etapa 2: Y = la celda, Z = suma de las 2H referencias
    signal y : std_logic_vector(WP-1 downto 0);
    signal z : std_logic_vector(WP + ceil_log2(2*H) - 1 downto 0);
    signal fin2      : STD_LOGIC;
    signal k2        : std_logic_vector(ceil_log2(N)-1 downto 0);

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if v1 = '1' then
                if pri1 = '1' then
                    y <= q;
                    z <= (others => '0');
                else
                    z <= z + q;
                end if;
            end if;
            fin2 <= v1 and ult1 and not rst;
            k2   <= k1;
        end if;
    end process;

    -- ---- etapa 3: los dos lados de la comparación (un producto: DSP)
    signal lado_y : std_logic_vector(WP + FT - 1 downto 0);
    signal lado_z : std_logic_vector(WZ - 1 downto 0);
    signal fin3      : STD_LOGIC;
    signal k3        : std_logic_vector(ceil_log2(N)-1 downto 0);

begin

    process(clk)
    begin
        if rising_edge(clk) then
            lado_y <= {y, (others => '0')} & (others => '0');
            lado_z <= z * TQ(WT-1 downto 0);
            fin3   <= fin2 and not rst;
            k3     <= k2;
        end if;
    end process;

    -- ---- etapa 4: decisión y máscara
    signal dets : std_logic_vector(N/2-1 downto 0);

begin

    process(clk)
    begin
        if rising_edge(clk) then
            det_val <= fin3 and not rst;
            det_k   <= k3;
            det     <= (lado_y > lado_z);
            if rst = '1' then
                dets <= (others => '0');
            else
                if fin3 = '1' then
                    dets(to_integer(unsigned(k3))) <= (lado_y > lado_z);
                end if;
            end if;
        end if;
    end process;

end Behavioral;
