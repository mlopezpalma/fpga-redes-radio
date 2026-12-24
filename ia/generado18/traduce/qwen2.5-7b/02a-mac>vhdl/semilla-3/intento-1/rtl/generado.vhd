library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use STD.TEXTIO.ALL;

entity mac is
    generic (
        WA   : integer := 16;  -- bits de a (con signo)
        WB   : integer := 16;  -- bits de b (con signo)
        WACC : integer := 40   -- bits del acumulador: WA + WB + bits de guarda
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        en  : in std_logic;   -- hay una pareja (a, b) válida
        clr : in std_logic;   -- primera pareja de una suma nueva
        a   : in signed(WA-1 downto 0);
        b   : in signed(WB-1 downto 0);
        acc : out signed(WACC-1 downto 0);
        val : out std_logic   -- acc incluye una pareja nueva
    );
end entity mac;

architecture Behavioral of mac is
    signal ar, br : signed(WA-1 downto 0) := (others => '0');
    signal p      : signed(WA+WB-1 downto 0) := (others => '0');
    signal en1, clr1, en2, clr2 : std_logic := '0';
begin
    process(clk)
    begin
        if rising_edge(clk) then
            ar <= a;
            br <= b;
            en1  <= rst or not en;
            clr1 <= clr;
        end if;
    end process;

    process(clk)
    begin
        if rising_edge(clk) then
            p    <= ar * br;
            en2  <= rst or not en1;
            clr2 <= clr1;
        end if;
    end process;

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                acc <= (others => '0');
            elsif en2 = '1' then
                acc <= std_logic_vector(unsigned('0' & clr2 & std_logic_vector(acc)) + unsigned(std_logic_vector(p)));
            end if;
            val <= not rst and en2;
        end if;
    end process;

end architecture Behavioral;
