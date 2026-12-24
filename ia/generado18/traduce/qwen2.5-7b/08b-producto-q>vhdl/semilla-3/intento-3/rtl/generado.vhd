library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use STD.TEXTIO.ALL;

entity producto_q is
    generic (
        W : integer := 16;  -- bits de a, b e y (con signo)
        F : integer := 15   -- bits fraccionarios
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        a : in signed(W-1 downto 0);
        b : in signed(W-1 downto 0);
        y : out signed(W-1 downto 0)
    );
end entity producto_q;

architecture Behavioral of producto_q is
    signal p : signed(2*W-1 downto 0);
    signal mitad : signed(2*W+1 downto 0);
    signal r : signed(2*W+1 downto 0);
    signal q : signed(2*W-F downto 0);
    constant MAX : signed(W-1 downto 0) := to_signed(to_integer(unsigned("1" & (W-1=>'0'))), W);
    constant MIN : signed(W-1 downto 0) := to_signed(to_integer(unsigned("1" & (W-1=>'0') - 1)), W);
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                p <= (others => '0');
                y <= (others => '0');
            else
                p <= a * b;
                mitad <= (to_signed(2**(F-1)) - 1) + p(F);
                r <= p + mitad;
                q <= r >> F;
                if q > MAX then
                    y <= MAX;
                elsif q < MIN then
                    y <= MIN;
                else
                    y <= q(W-1 downto 0);
                end if;
            end if;
        end if;
    end process;
end architecture Behavioral;
