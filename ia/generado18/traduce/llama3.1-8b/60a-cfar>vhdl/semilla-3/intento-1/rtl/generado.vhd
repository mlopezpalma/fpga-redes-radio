library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity cfar is
    Generic (
        N : natural := 128; -- bins
        WP : natural := 35; -- bits de la potencia
        H : natural := 4;   -- referencias a cada lado
        G : natural := 2;   -- guardas a cada lado
        FT : natural := 8;  -- umbral t = TQ / 2^FT
        WT : natural := 12; -- bits de la potencia de TQ
        TQ : natural := 87;  -- umbral
        KMIN : natural := 1; -- bins que se deciden
        KMAX : natural := 63; -- bins que se deciden
        CB : natural := 4;   -- bins por canal
        C : natural := 15     -- canales
    );
    Port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        ent_val : in STD_LOGIC;
        ent_k : in std_logic_vector(N-1 downto 0);
        ent_pot : in std_logic_vector(WP-1 downto 0);
        det_val : out STD_LOGIC;
        det_k : out std_logic_vector(N-1 downto 0);
        det : out STD_LOGIC;
        ocu_val : out STD_LOGIC;
        ocu_mask : out std_logic_vector(C-1 downto 0);
        ocupado : out STD_LOGIC
    );
end cfar;

architecture Behavioral of cfar is

    -- ---- memoria del espectro (escritura del flujo, lectura síncrona: BRAM)
    type mem_type is array (0 to N-1) of std_logic_vector(WP-1 downto 0);
    signal mem : mem_type;

begin
    process(clk)
        variable k, dir, s : natural;
        variable v0, pri0, ult0 : boolean;
        variable q : std_logic_vector(WP-1 downto 0);
        variable y, z : std_logic_vector(WP+FT-1 downto 0);
        variable fin2, fin3 : boolean;
    begin
        if rising_edge(clk) then
            v0 <= false;
            if rst = '1' then
                ocupado <= '0';
            elsif not ocupado then
                if ent_val and ent_k = N-1 then
                    ocupado <= '1';  k := KMIN;  s := 0;
                end if;
            else
                v0   <= true;
                dir  := (s = 0) ? k : (s <= H) ? (k - G - s) : (k + G + (s - H));
                pri0 <= (s = 0);
                ult0 <= (s = 2 * H);
                if s = 2 * H then
                    s := 0;
                    if k = KMAX then
                        ocupado <= '0';
                    else
                        k := k + 1;
                    end if;
                else
                    s := s + 1;
                end if;
            end if;

            -- ---- etapa 1: lectura
            q := mem(dir);
            v1 <= v0 and not rst;  pri1 <= pri0;  ult1 <= ult0;

            -- ---- etapa 2: Y = la celda, Z = suma de las 2H referencias
            if v1 then
                if pri1 then
                    y := q;
                    z := (others => '0');
                else
                    z := z + q;
                end if;
            fin2 <= v1 and ult1 and not rst;

            -- ---- etapa 3: los dos lados de la comparación (un producto: DSP)
            lado_y <= y & (others => '0');
            lado_z <= z * TQ(WT-1 downto 0);
            fin3   <= fin2 and not rst;

            -- ---- etapa 4: decisión y máscara
            if rising_edge(clk) then
                det_val <= fin3 and not rst;
                det_k   <= k;
                det     <= (lado_y > lado_z);
                if rst = '1' then
                    dets <= (others => '0');
                elsif fin3 then
                    dets(k) <= (lado_y > lado_z);
                end if;

                -- máscara de ocupación
                ocu_val <= cierra;
                if cierra then
                    for i in 1 to C loop
                        ocu_mask(i-1) <= dets(CB*i-1) or dets(CB*i) or dets(CB*i+1);
                    end loop;
                end if;

            end if;
        end if;
    end process;

end Behavioral;
