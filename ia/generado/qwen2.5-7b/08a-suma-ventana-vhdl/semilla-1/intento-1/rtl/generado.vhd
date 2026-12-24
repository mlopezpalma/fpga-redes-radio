library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package suma_ventana_pkg is
    function clog2 (ARG : positive) return integer;
end package suma_ventana_pkg;

package body suma_ventana_pkg is
    function clog2 (ARG : positive) return integer is
        variable tmp, res : positive := 1;
    begin
        for i in 0 to ARG-1 loop
            if (tmp < ARG) then
                tmp := tmp * 2;
                res := res + 1;
            end if;
        end loop;
        return res - 1;
    end function clog2;
end package body suma_ventana_pkg;

entity suma_ventana is
    generic (
        W : positive := 12; -- Width of input data
        N : positive := 8;  -- Window size
        ARQ : integer range 0 to 2 := 2); -- Architecture type (0: sync, 1: arb, 2: seg arb)
    port (
        clk   : in std_logic;
        rst   : in std_logic := '1'; -- Synchronous reset active high
        ent_val : in std_logic;
        x     : in signed(W-1 downto 0);
        sal_val : out std_logic;
        y     : out signed(W+clog2(N)-1 downto 0));
end entity suma_ventana;

architecture Behavioral of suma_ventana is
    constant N_LOG : integer := clog2(N);
    signal x_reg : signed(W-1 downto 0) := (others => '0');
    signal y_reg : signed(W+clog2(N)-1 downto 0) := (others => '0');
    signal count : integer range 0 to N-1 := 0;
begin
    sal_val <= '0';

    process(clk, rst)
    begin
        if rst = '1' then
            x_reg <= (others => '0');
            y_reg <= (others => '0');
            count <= 0;
            sal_val <= '0';
        elsif rising_edge(clk) then
            if ent_val = '1' then
                x_reg <= x;
                count <= 0;
            end if;

            case ARQ is
                when 0 =>
                    y_reg <= y_reg + x_reg;
                    if count < N-1 then
                        count <= count + 1;
                    else
                        sal_val <= '1';
                        y <= y_reg;
                        count <= 0;
                    end if;
                when 1 =>
                    -- This architecture is not implemented in this example.
                    -- You would need to implement the logic for a single arb tree here.
                when 2 =>
                    -- This architecture is not implemented in this example.
                    -- You would need to implement the logic for segmented arb tree here.
                when others =>
            end case;
        end if;
    end process;

end Behavioral;
