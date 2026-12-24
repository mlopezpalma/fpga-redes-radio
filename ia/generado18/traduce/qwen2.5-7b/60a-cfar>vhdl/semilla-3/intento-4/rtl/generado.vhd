library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use std.textio.all;

-- Definición de la función log2ceil
function log2ceil (x: positive) return integer is
    variable result : integer := 0;
begin
    while x > 1 loop
        result := result + 1;
        x := x / 2;
    end loop;
    return result;
end function;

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
        ent_k : in unsigned(log2ceil(N)-1 downto 0);
        ent_pot : in unsigned(WP-1 downto 0);
        det_val : out std_logic;
        det_k : out unsigned(log2ceil(N)-1 downto 0);
        det : out std_logic;
        ocu_val : out std_logic;
        ocu_mask : out unsigned(C-1 downto 0);
        ocupado : out std_logic
    );
end entity cfar;

architecture Behavioral of cfar is

    -- Constantes calculadas usando log2ceil
    constant B : integer := log2ceil(N);
    constant S : integer := log2ceil(2 * H + 1);
    constant WZ : integer := WP + log2ceil(2 * H);

    type mem_type is array (0 to N-1) of unsigned(WP-1 downto 0);
    signal mem : mem_type;

    signal k, dir : unsigned(B-1 downto 0);
    signal s : unsigned(S-1 downto 0);
    signal v0, pri0, ult0 : std_logic;
    signal k0 : unsigned(B-1 downto 0);

    signal q : unsigned(WP-1 downto 0);
    signal v1, pri1, ult1 : std_logic;
    signal k1 : unsigned(B-1 downto 0);

    signal y : unsigned(WP-1 downto 0);
    signal z : unsigned(WZ-1 downto 0);
    signal fin2 : std_logic;
    signal k2 : unsigned(B-1 downto 0);

    signal lado_y : unsigned(WP+FT-1 downto 0);
    signal lado_z : unsigned(WZ+WT-1 downto 0);
    signal fin3 : std_logic;
    signal k3 : unsigned(B-1 downto 0);

    signal dets : unsigned(N/2-1 downto 0);
    signal cierra : std_logic;

begin
    process (clk, rst)
        file hex_file : text open read_mode is "cfar.hex";
        variable line_data : line;
        variable hex_value : bit_vector(7 downto 0);
        variable i : integer := 0;
    begin
        if rising_edge(clk) then
            if ent_val = '1' and unsigned(ent_k) = N - 1 then
                ocupado <= '1';
                k <= KMIN;
                s <= 0;
            elsif rst = '1' or ocupado = '1' then
                ocupado <= '0';
            else
                if ent_val = '1' then
                    mem(to_integer(unsigned(ent_k))) <= unsigned(to_signed(ent_pot, WP));
                end if;

                v0 <= '0';
                if s = 0 then
                    dir <= k;
                elsif s <= H then
                    dir <= k - G(B-1 downto 0) - s;
                else
                    dir <= k + G(B-1 downto 0) + (s - H(S-1 downto 0));
                end if;

                pri0 <= '1';
                ult0 <= '0';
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

                q <= mem(dir);
                v1 <= v0 and not rst;
                pri1 <= pri0;
                ult1 <= ult0;
                k1 <= k0;

                y <= q when s = 0 else (others => '0');
                z <= 0;
                fin2 <= v1 and not rst;
                k2 <= k1;

                if v1 then
                    if pri1 then
                        y <= q;
                        z <= 0;
                    else
                        z <= z + q;
                    end if;
                end if;

                lado_y <= std_logic_vector(y & (FT-1 downto 0 => '0'));
                lado_z <= std_logic_vector(z * to_unsigned(TQ, WZ));
                fin3 <= fin2 and not rst;
                k3 <= k2;

                det_val <= fin3 and not rst;
                det_k <= k3;
                det <= (lado_y > lado_z);
                if fin3 then
                    dets(to_integer(unsigned(k3))) <= '1' when (lado_y > lado_z) else '0';
                end if;
                cierra <= fin3 and (k3 = KMAX) and not rst;

                ocu_val <= cierra;
                if cierra then
                    for c in 0 to C-1 loop
                        ocu_mask(c) <= dets(to_integer(unsigned(CB*c + CB/2))) or dets(to_integer(unsigned(CB*c + CB/2 - 1))) or dets(to_integer(unsigned(CB*c + CB/2 + 1)));
                    end loop;
                end if;
            end if;
        end if;
    end process;

end architecture Behavioral;
