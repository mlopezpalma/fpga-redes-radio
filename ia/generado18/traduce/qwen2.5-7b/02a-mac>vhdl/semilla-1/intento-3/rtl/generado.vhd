library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity mac is
    generic (
        WA   : natural := 16;  -- bits de a (con signo)
        WB   : natural := 16;  -- bits de b (con signo)
        WACC : natural := 40   -- bits del acumulador: WA + WB + bits de guarda
    );
    port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        en  : in STD_LOGIC;   -- hay una pareja (a, b) válida
        clr : in STD_LOGIC;   -- primera pareja de una suma nueva
        a   : in SIGNED(WA-1 downto 0);
        b   : in SIGNED(WB-1 downto 0);
        acc : out SIGNED(WACC-1 downto 0);
        val : out STD_LOGIC   -- acc incluye una pareja nueva
    );
end entity mac;

architecture behavior of mac is

    signal ar, br : signed(WA-1 downto 0);
    signal p      : signed(WA+WB-1 downto 0);
    signal en1, clr1, en2, clr2 : std_logic;

begin

    process(clk)
    begin
        if rising_edge(clk) then
            ar <= a;
            br <= b;
            en1 <= rst or not en;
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
                acc <= ((clr2 = '1'), others => '0') when clr2 else acc + p;
            end if;
            val <= not rst and en2;
        end if;
    end process;

end architecture behavior;
