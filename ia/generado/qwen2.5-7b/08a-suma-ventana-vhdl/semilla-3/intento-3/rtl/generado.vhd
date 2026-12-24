library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

package suma_ventana_pkg is
   function clog2 (N : positive) return natural;
end package suma_ventana_pkg;

package body suma_ventana_pkg is
   function clog2 (N : positive) return natural is
      variable temp_n, temp_log2 : positive := N;
   begin
      for i in 0 to 31 loop
         if temp_n <= 1 then
            return i - 1;
         end if;
         temp_n := temp_n / 2;
      end loop;
      return 31; -- Should never reach here
   end function clog2;
end package body suma_ventana_pkg;

entity suma_ventana is
   generic (
      W : positive := 12;
      N : positive := 8;
      ARQ : integer range 0 to 2 := 2);
   port (
      clk, rst : in std_logic;
      ent_val : in std_logic;
      x : in signed(W-1 downto 0);
      y : out signed(W+clog2(N)-1 downto 0);
      sal_val : out std_logic);
end entity suma_ventana;

architecture Behavioral of suma_ventana is
   signal s_x_reg : signed(W+clog2(N)-1 downto 0) := (others => '0');
   signal s_sal_val_reg : std_logic := '0';
begin
   process (clk, rst)
      variable v_x_reg : signed(W-1 downto 0);
      variable v_y_reg : signed(W+clog2(N)-1 downto 0);
   begin
      if rst = '1' then
         s_x_reg <= (others => '0');
         s_sal_val_reg <= '0';
      elsif rising_edge(clk) then
         if ent_val = '1' then
            v_x_reg := x;
            v_y_reg := resize(signed(s_x_reg(0 to W-1)) + v_x_reg, W+clog2(N)-1);
            s_x_reg(W+clog2(N)-1 downto 0) <= v_y_reg & v_x_reg(W-1);
         end if;
         if ARQ = 0 or ARQ = 1 then
            s_sal_val_reg <= '1' after 2 ns;
         else
            s_sal_val_reg <= '1' after (2 + clog2(N)) ns;
         end if;
      end if;
   end process;

   y <= s_x_reg when sal_val = '1' else (others => '0');
   sal_val <= s_sal_val_reg;
end architecture Behavioral;
