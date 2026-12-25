library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity producto_vuelta is
    generic (
        W : positive := 16;
        F : natural := 15
    );
    port (
        clk, rst : in std_logic;
        a, b     : in signed(W-1 downto 0);
        y        : out signed(W-1 downto 0);
        desb     : out std_logic
    );
end entity producto_vuelta;

architecture Behavioral of producto_vuelta is
    signal prod_reg : signed(W+1 downto 0);
begin
    process(clk, rst)
    begin
        if rst = '1' then
            y <= (others => '0');
            desb <= '0';
            prod_reg <= (others => '0');
        elsif rising_edge(clk) then
            if to_integer(prod_reg(W+1 downto W)) /= 0 then
                y <= resize(prod_reg, W);
                desb <= '1';
            else
                prod_reg <= signed(resize(unsigned(a * b), W + 1));
                y <= resize(prod_reg, W);
                desb <= '0';
            end if;
        end if;
    end process;
end architecture Behavioral;

entity producto_vuelta_verilog is
    generic (
        W : integer = 16;
        F : integer = 15
    );
    port (
        clk, rst : input bit;
        a, b     : input signed(W-1 downto 0);
        y        : output signed(W-1 downto 0);
        desb     : output bit
    );
end entity producto_vuelta_verilog;

architecture Behavioral of producto_vuelta_verilog is
    signal prod_reg : signed(W+1 downto 0);
begin
    process(clk, rst)
    begin
        if rst = '1' then
            y <= 0;
            desb <= '0';
            prod_reg <= 0;
        elsif rising_edge(clk) then
            if to_integer(prod_reg(W+1 downto W)) /= 0 then
                y <= prod_reg(W-1 downto 0);
                desb <= '1';
            else
                prod_reg <= signed({prod_reg(F-1:0), a * b});
                y <= prod_reg(W-1 downto 0);
                desb <= '0';
            end if;
        end if;
    end process;
end architecture Behavioral;
