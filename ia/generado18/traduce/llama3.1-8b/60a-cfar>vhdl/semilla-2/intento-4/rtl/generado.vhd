library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity cfar is
    Generic (
        N   : integer := 128; -- bins
        WP  : integer := 35;  -- bits de la potencia
        H   : integer := 4;   -- referencias a cada lado
        G   : integer := 2;   -- guardas a cada lado
        FT  : integer := 8;   -- umbral t = TQ / 2^FT
        WT  : integer := 12;  -- bits de la potencia TQ
        TQ  : integer := 87;  -- valor de TQ (87)
        KMIN: integer := 1;   -- bins que se deciden
        KMAX: integer := 63;  -- bins que se deciden
        CB  : integer := 4;   -- bins por canal
        C   : integer := 15    -- canales
    );
    Port (
        clk       : in STD_LOGIC;
        rst       : in STD_LOGIC;
        ent_val   : in STD_LOGIC;
        ent_k     : in unsigned ((N-1) downto 0);
        ent_pot   : in signed (WP-1 downto 0);
        det_val   : out STD_LOGIC;
        det_k     : out unsigned ((N-1) downto 0);
        det       : out STD_LOGIC;
        ocu_val   : out STD_LOGIC;
        ocu_mask  : out signed (C-1 downto 0);
        ocupado   : out STD_LOGIC
    );
end cfar;

architecture Behavioral of cfar is

    type mem_type is array (natural range <>) of signed (WP-1 downto 0);

    signal mem     : mem_type (0 to N-1) := (others => (others => '0'));
    signal k       : unsigned ((N-1) downto 0);
    signal dir     : unsigned ((N-1) downto 0);
    signal s       : unsigned ((2 * H)-1 downto 0);
    signal v0      : STD_LOGIC;
    signal pri0    : STD_LOGIC;
    signal ult0    : STD_LOGIC;
    signal k0      : unsigned ((N-1) downto 0);

    signal q       : signed (WP-1 downto 0);
    signal v1      : STD_LOGIC;
    signal pri1    : STD_LOGIC;
    signal ult1    : STD_LOGIC;
    signal k1      : unsigned ((N-1) downto 0);

    signal y       : signed (WP-1 downto 0);
    signal z       : signed (WP + 2 * G-1 downto 0);
    signal fin2    : STD_LOGIC;
    signal k2      : unsigned ((N-1) downto 0);

    signal lado_y  : signed (WP + FT-1 downto 0);
    signal lado_z  : signed (WP + WT-1 downto 0);
    signal fin3    : STD_LOGIC;
    signal k3      : unsigned ((N-1) downto 0);

    signal dets    : signed (N/2-1 downto 0);
    signal cierra  : STD_LOGIC;

begin

    -- Memoria del espectro
    process(clk)
    begin
        if rising_edge(clk) then
            if ent_val = '1' then
                mem(ent_k) <= ent_pot;
            end if;
        end if;
    end process;

    -- Etapa 0: bin k, lectura s (0: la celda; 1..H: izquierda; H+1..2H: derecha)
    process(clk)
    begin
        if rising_edge(clk) then
            v0 <= '0';
            if rst = '1' then
                ocupado <= '0';
            elsif not ocupado then
                if ent_val = '1' and ent_k = N-1 then
                    ocupado <= '1'; k <= KMIN; s <= (others => '0');
                end if;
            else
                v0 <= '1';
                dir <= (s = "000") ? k : (s(N-1 downto H+1) = "00") ? (k - G) : (k + G);
                pri0 <= (s(0) = '0');
                ult0 <= (s(H) = '0');
                k0   <= k;
                if s = 2 * H then
                    s <= (others => '0');
                    if k = KMAX then
                        ocupado <= '0';
                    else
                        k <= k + 1;
                    end if;
                else
                    s <= s + 1;
                end if;
            end if;
        end if;
    end process;

    -- Etapa 1: lectura
    process(clk)
    begin
        if rising_edge(clk) then
            q <= mem(dir);
            v1 <= v0 and (not rst); pri1 <= pri0; ult1 <= ult0; k1 <= k0;
        end if;
    end process;

    -- Etapa 2: Y = la celda, Z = suma de las 2H referencias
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
            fin2 <= v1 and ult1 and (not rst);
            k2   <= k1;
        end if;
    end process;

    -- Etapa 3: los dos lados de la comparación (un producto: DSP)
    process(clk)
    begin
        if rising_edge(clk) then
            lado_y <= signed(WP-1 downto 0) & y; -- Corregido aquí
            lado_z <= z * TQ;
            fin3   <= fin2 and (not rst);
            k3     <= k2;
        end if;
    end process;

    -- Etapa 4: decisión y máscara
    process(clk)
    begin
        det_val <= fin3 and (not rst);
        det_k   <= k3;
        det     <= (lado_y > lado_z);
        if rst = '1' then
            dets <= (others => '0');
        elsif fin3 = '1' then
            dets(k3) <= (lado_y > lado_z);
        end if;

        cierra  <= fin3 and (k3 = KMAX) and (not rst);
        ocu_val <= cierva; -- Corregido aquí

        if cierva = '1' then
            for c in 1 to C loop
                ocu_mask(c-1) <= dets(CB*c-1) or dets(CB*c) or dets(CB*c+1);
            end loop;
        end if;
    end process;

end Behavioral;
