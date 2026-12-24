library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.suma_ventana_pkg.all;

entity suma_ventana is
    generic (
        W : natural := 12; -- Width of the input and output data
        N : natural := 8;  -- Window size
        ARQ : string := "2" -- Architecture type: "0", "1", or "2"
    );
    port (
        clk : in std_logic;
        rst : in std_logic := '0'; -- Synchronous reset active high
        ent_val : in std_logic;
        x : in signed(W-1 downto 0);
        sal_val : out std_logic;
        y : out signed(W+clog2(N)-1 downto 0)
    );
end entity suma_ventana;

architecture Behavioral of suma_ventana is
    signal shift_reg : signed(W+clog2(N)-1 downto 0) := (others => '0');
    signal sum_reg : signed(W+clog2(N)-1 downto 0);
begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                shift_reg <= (others => '0');
            elsif ent_val = '1' then
                case ARQ is
                    when "0" =>
                        shift_reg <= x;
                        sum_reg <= x;
                        sal_val <= '1';
                        wait for 2 ns; -- Latency of 2 cycles
                        y <= sum_reg;
                        sal_val <= '0';
                    when "1" =>
                        shift_reg(0) <= x(W-1);
                        shift_reg(W+clog2(N)-2 downto 1) <= shift_reg(W+clog2(N)-3 downto 0);
                        sum_reg <= shift_reg + x;
                        sal_val <= '1';
                        wait for 2 ns; -- Latency of 2 cycles
                        y <= sum_reg;
                        sal_val <= '0';
                    when "2" =>
                        if N = 1 then
                            shift_reg(0) <= x(W-1);
                            sum_reg <= x;
                        else
                            shift_reg(0) <= x(W-1);
                            shift_reg(W+clog2(N)-2 downto 1) <= shift_reg(W+clog2(N)-3 downto 0);
                            sum_reg <= shift_reg + x;
                        end if;
                        sal_val <= '1';
                        wait for (2 + clog2(N)) ns; -- Latency of 2 + log2(N) cycles
                        y <= sum_reg;
                        sal_val <= '0';
                    when others => null;
                end case;
            else
                sal_val <= '0';
                y <= shift_reg;
            end if;
        end if;
    end process;

end architecture Behavioral;
