-- 17a-media-exp: media exponencial con signo, y += (x - y)/2^K, G bits de guarda
-- Misma entidad y mismo comportamiento ciclo a ciclo que media_exp.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity media_exp is
    generic (W : positive := 16; K : natural := 4; G : positive := 4);
    port (
        clk, rst : in  std_logic;
        x        : in  signed(W - 1 downto 0);
        x_val    : in  std_logic;
        y        : out signed(W - 1 downto 0);
        y_val    : out std_logic
    );
end entity;

architecture rtl of media_exp is
    signal acc : signed(W + G - 1 downto 0) := (others => '0');   -- y·2^G
    signal v1  : std_logic := '0';
begin
    process (clk)
        variable dif : signed(W + G downto 0);
        variable red : signed(W + G - 1 downto 0);
    begin
        if rising_edge(clk) then
            dif := shift_left(resize(x, W + G + 1), G) - resize(acc, W + G + 1);
            red := acc + to_signed(2 ** (G - 1), W + G);
            if rst = '1' then
                acc   <= (others => '0');
                v1    <= '0';
                y_val <= '0';
            else
                if x_val = '1' then
                    acc <= acc + resize(shift_right(dif, K), W + G);
                end if;
                v1    <= x_val;
                y_val <= v1;
            end if;
            y <= resize(shift_right(red, G), W);
        end if;
    end process;
end architecture;
