library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity cfar is
    generic (
        N     : integer := 128; -- bins
        WP    : integer := 35;  -- bits de la potencia
        H     : integer := 4;   -- referencias a cada lado
        G     : integer := 2;   -- guardas a cada lado
        FT    : integer := 8;   -- umbral t = TQ / 2^FT
        WT    : integer := 12;  -- bits del umbral
        TQ    : natural := 87;  -- valor del umbral
        KMIN  : integer := 1;   -- bin mínimo para decisión
        KMAX  : integer := 63;  -- bin máximo para decisión
        CB    : integer := 4;   -- bins por canal
        C     : integer := 15   -- canales
    );
    port (
        clk  : in std_logic;
        rst  : in std_logic;
        ent_val : in std_logic;
        ent_k  : in unsigned(log2(N)-1 downto 0);
        ent_pot: in unsigned(WP-1 downto 0);
        det_val : out std_logic;
        det_k   : out unsigned(log2(N)-1 downto 0);
        det     : out std_logic;
        ocu_val : out std_logic;
        ocu_mask: out unsigned(C-1 downto 0);
        ocupado : out std_logic
    );
end entity cfar;

architecture Behavioral of cfar is
    constant B : integer := log2(N);
    constant S : integer := log2(2 * H + 1);
    constant WZ : integer := WP + log2(2 * H);

    type mem_type is array (0 to N-1) of unsigned(WP-1 downto 0);
    signal mem : mem_type;
    
    signal k, dir : unsigned(B-1 downto 0);
    signal s      : unsigned(S-1 downto 0);
    signal v0, pri0, ult0 : std_logic;
    signal k0     : unsigned(B-1 downto 0);

    signal q, y   : unsigned(WP-1 downto 0);
    signal z      : unsigned(WZ-1 downto 0);
    signal fin2   : std_logic;

    signal lado_y : unsigned(WP+FT-1 downto 0);
    signal lado_z : unsigned(WZ+WT-1 downto 0);
    signal fin3   : std_logic;
    
    signal dets : unsigned(N/2-1 downto 0);
    signal cierra : std_logic;

begin
    process (clk, rst)
    begin
        if rising_edge(clk) then
            if ent_val = '1' and to_integer(ent_k) = N - 1 then
                ocupado <= '1';
                k <= unsigned(to_unsigned(KMIN, B));
                s <= to_unsigned(0, S);
            elsif rst = '1' then
                ocupado <= '0';
            else
                if not ocupado = '1' then
                    v0 <= '0';
                    if ent_val = '1' and to_integer(ent_k) = N - 1 then
                        ocupado <= '1';
                        k <= unsigned(to_unsigned(KMIN, B));
                        s <= to_unsigned(0, S);
                    end if;
                else
                    v0 <= '1';
                    dir <= (s = to_unsigned(0, S)) ? k : 
                           (s <= to_unsigned(H, S)) ? k - G(B-1 downto 0) - s :
                           k + G(B-1 downto 0) + (s - H(S-1 downto 0));
                    pri0 <= (s = to_unsigned(0, S));
                    ult0 <= (s = to_unsigned(H, S));
                    k0 <= k;
                    if s = to_unsigned(H, S) then
                        s <= to_unsigned(0, S);
                        if k = unsigned(to_unsigned(KMAX, B)) then
                            ocupado <= '0';
                        else 
                            k <= k + 1;
                        end if;
                    else 
                        s <= s + 1;
                    end if;
                end if;
            end if;

            q <= mem(to_integer(dir));
            v1 <= v0 and not rst;
            pri1 <= pri0;
            ult1 <= ult0;
            k1 <= k0;

            y <= q when pri1 = '1' else (others => '0');
            z <= 0 when pri1 = '1' else (others => '0');

            if v1 = '1' then
                if pri1 = '1' then
                    y <= q;
                    z <= 0;
                else 
                    z <= z + q;
                end if;
            end if;

            fin2 <= v1 and not ult1 and not rst;
            k2 <= k1;

            lado_y <= std_logic_vector(unsigned(y) & (FT-1 downto 0 => '0'));
            lado_z <= unsigned(z) * TQ;
            fin3 <= fin2 and not rst;
            k3 <= k2;

            det_val <= fin3 and not rst;
            det_k   <= k3;
            det     <= std_logic(lado_y > unsigned(lado_z));
            
            if fin3 = '1' then
                dets(to_integer(k3)) <= std_logic(lado_y > unsigned(lado_z));
                cierra <= fin3 and (k3 = KMAX) and not rst;
                ocu_val <= cierra;
                if cierra = '1' then
                    for c in 0 to C-1 loop
                        ocu_mask(c) <= dets(to_integer(C * c + CB - 2)) or 
                                       dets(to_integer(C * c + CB - 1)) or 
                                       dets(to_integer(C * c + CB));
                    end loop;
                end if;
            end if;
        end if;
    end process;

    process (clk, rst)
    begin
        if rising_edge(clk) then
            mem(to_integer(unsigned(ent_k))) <= unsigned(ent_pot);
        end if;
    end process;
end architecture Behavioral;
