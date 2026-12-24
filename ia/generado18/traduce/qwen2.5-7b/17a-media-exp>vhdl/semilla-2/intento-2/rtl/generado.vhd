library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use STD.TEXTIO.ALL;

entity media_exp is
    generic (
        W : integer := 16;                    -- bits de x e y, con signo
        K : integer := 4;                     -- alfa = 2^-K
        G : integer := 4                      -- bits de guarda (fracción de acc)
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        x : in signed(W-1 downto 0);
        x_val : in std_logic;
        y : out signed(W-1 downto 0);
        y_val : out std_logic
    );
end entity media_exp;

architecture Behavioral of media_exp is
    signal acc : signed(W+G-1 downto 0);           -- y·2^G, entre MIN·2^G y MAX·2^G
    signal v1 : std_logic;
begin

    process(clk)
        variable dif : signed(W+G+1 downto 0);
        variable red : signed(W-1 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                acc <= (others => '0');
                v1 <= '0';
                y_val <= '0';
            else
                if x_val = '1' then
                    dif := signed(resize(x, W+G+1)) - resize(acc, W+G+1);
                    red := shift_right(signed("0" & "0" & std_logic_vector(dif)), K);
                    acc <= resize(red, W+G-1) >>> G;
                end if;
                v1 <= x_val;
                y_val <= v1;
            end if;
        end if;
    end process;

    y <= acc(W-1 downto 0);                     -- redondeo al más cercano

end architecture Behavioral;
