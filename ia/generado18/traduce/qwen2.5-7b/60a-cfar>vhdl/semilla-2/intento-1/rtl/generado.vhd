library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use std.textio.all;

entity cfar is
    generic (
        N : integer := 128; WP : integer := 35; 
        H : integer := 4; G : integer := 2; 
        FT : integer := 8; WT : integer := 12; TQ : integer := 87; 
        KMIN : integer := 1; KMAX : integer := 63; 
        CB : integer := 4; C : integer := 15
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        ent_val : in std_logic;
        ent_k : in unsigned(log2(N)-1 downto 0);
        ent_pot : in signed(WP-1 downto 0);
        det_val : out std_logic;
        det_k : out unsigned(log2(N)-1 downto 0);
        det : out std_logic;
        ocu_val : out std_logic;
        ocu_mask : out unsigned(C-1 downto 0);
        ocupado : out std_logic
    );
end cfar;

architecture Behavioral of cfar is
    constant B : integer := log2(N);
    constant S : integer := log2(2 * H + 1);
    constant WZ : integer := WP + log2(2 * H);

    type mem_type is array (0 to N-1) of signed(WP-1 downto 0);
    signal mem : mem_type;
    
    signal k, dir : unsigned(B-1 downto 0);
    signal s : unsigned(S-1 downto 0);
    signal v0, pri0, ult0 : std_logic;
    signal k0 : unsigned(B-1 downto 0);
    signal izq : unsigned(B-1 downto 0);
    signal der : unsigned(B-1 downto 0);

    signal q : signed(WP-1 downto 0);
    signal v1, pri1, ult1 : std_logic;
    signal k1 : unsigned(B-1 downto 0);

    signal y : signed(WP-1 downto 0);
    signal z : unsigned(WZ-1 downto 0);
    signal fin2 : std_logic;
    signal k2 : unsigned(B-1 downto 0);

    signal lado_y : signed(WP+FT-1 downto 0);
    signal lado_z : unsigned(WZ+WT-1 downto 0);
    signal fin3 : std_logic;
    signal k3 : unsigned(B-1 downto 0);

    signal dets : unsigned(N/2-1 downto 0);
    signal cierra : std_logic;

begin
    process (clk, rst)
        file mem_file : text open read_mode is "cfar.hex";
        variable line_in : line;
        variable value : signed(WP-1 downto 0);
    begin
        if rising_edge(clk) then
            if ent_val and to_integer(ent_k) = N - 1 then
                ocupado <= '1';
                k <= KMIN;
                s <= 0;
            elsif not ocupado then
                if ent_val and to_integer(ent_k) = N - 1 then
                    ocupado <= '1';
                    k <= KMIN;
                    s <= 0;
                end if;
            else
                v0 <= '0';
                dir <= (s = 0) ? k : (s <= H) ? k - G(B-1 downto 0) - s : k + G(B-1 downto 0) + (s - H(S-1 downto 0));
                pri0 <= (s = 0);
                ult0 <= (s = 2 * H);
                k0 <= k;
                if s = 2 * H then
                    s <= 0;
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

        v1 <= v0 and not rst;
        pri1 <= pri0;
        ult1 <= ult0;
        k1 <= k0;

        q <= mem(to_integer(dir));
        
        y <= q when pri1 else z + q;
        fin2 <= v1 and not ult1 and not rst;
        k2 <= k1;

        lado_y <= std_logic_vector(y) & (FT-1 downto 0 => '0');
        lado_z <= to_unsigned(TQ, WZ+WT);
        fin3 <= fin2 and not rst;
        k3 <= k2;

        det_val <= fin3 and not rst;
        det_k <= k3;
        det <= std_logic(y > to_signed(to_integer(lado_z), WP));
        
        if fin3 and (k3 = KMAX) and not rst then
            cierra <= '1';
            ocu_val <= cierra;
            for c in 0 to C-1 loop
                ocu_mask(c) <= dets(CB*c + 2 downto CB*c) or dets(CB*c + 3);
            end loop;
        else
            ocu_val <= '0';
        end if;

        if not rst then
            for c in 0 to C-1 loop
                dets(CB*c + 2 downto CB*c) <= (others => '0');
            end loop;
        end if;

        if fin3 and k3 = KMAX and not rst then
            for i in 0 to N/2-1 loop
                dets(i) <= std_logic(y > to_signed(to_integer(lado_z), WP));
            end loop;
        end if;

    end process;

end Behavioral;
