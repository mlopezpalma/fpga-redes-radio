library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity media_exp is
    generic (
        W : natural := 16;   -- bits de x e y, con signo
        K : natural := 4;    -- alfa = 2^-K
        G : natural := 4     -- bits de guarda (fracción de acc)
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        x   : in signed(W-1 downto -W);
        x_val : in std_logic;
        y   : out signed(W-1 downto -W);
        y_val : out std_logic
    );
end media_exp;

architecture behavioral of media_exp is

    signal acc  : signed(W+G-1 downto -W-G) := (others => '0');
    signal v1   : std_logic := '0';

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                acc <= (others => '0');
                v1  <= '0';
                y_val <= '0';
            else
                if x_val = '1' then
                    acc <= acc + signed(std_logic_vector(signed(x) * (2**G) - signed(acc)) srl K);
                end if;
                v1 <= x_val;
                y_val <= v1;
            end if;
            y <= (signed(acc) + (2**(G-1))) srl G; -- redondeo al más cercano
        end if;
    end process;

end behavioral;
