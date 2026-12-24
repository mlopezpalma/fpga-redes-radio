library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity media_exp is
    generic (
        W : integer := 16;                    -- bits de x e y, con signo
        K : integer := 4;                     -- alfa = 2^-K
        G : integer := 4                      -- bits de guarda (fracción de acc)
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        x   : in signed(W-1 downto 0);
        x_val : in std_logic;
        y : out signed(W-1 downto 0);
        y_val : out std_logic
    );
end entity media_exp;

architecture behavioral of media_exp is
    signal acc : signed(W+G-1 downto 0);           -- y·2^G, entre MIN·2^G y MAX·2^G
    signal v1 : std_logic;
begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                acc   <= (others => '0');
                v1    <= '0';
                y_val <= '0';
            else
                if x_val = '1' then
                    acc <= acc + (signed(std_logic_vector(shift_right(signed(resize(x, W+G)), K))));
                end if;
                v1    <= x_val;
                y_val <= v1;
                y <= resize(acc(W-1 downto 0) + signed("000000000" & std_logic'('1')), W);
            end if;
        end if;
    end process;

end architecture behavioral;
