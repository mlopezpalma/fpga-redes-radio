library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity mac is
    Generic (
        WA   : natural := 16;  -- bits de a (con signo)
        WB   : natural := 16;  -- bits de b (con signo)
        WACC : natural := 40   -- bits del acumulador: WA + WB + bits de guarda
    );
    Port (
        clk      : in  STD_LOGIC;
        rst      : in  STD_LOGIC;
        en       : in  STD_LOGIC;
        clr      : in  STD_LOGIC;
        a        : in  signed(WA-1 downto 0);
        b        : in  signed(WB-1 downto 0);
        acc      : out signed(WACC-1 downto 0);
        val      : out STD_LOGIC
    );
end mac;

architecture Behavioral of mac is

    signal ar : signed(WA-1 downto 0);
    signal br : signed(WB-1 downto 0);

begin

    -- etapa 1: registros de entrada (AREG y BREG del DSP)
    process(clk, rst)
    begin
        if rising_edge(rst) then
            ar <= conv_signed(0, WA, 32);
            br <= conv_signed(0, WB, 32);
            en1  <= '0';
            clr1 <= '0';
        elsif rising_edge(clk) then
            ar <= a;
            br <= b;
            en1  <= rst ? '0' : en;
            clr1 <= clr;
        end if;
    end process

    -- etapa 2: producto de WA + WB bits (MREG)
    signal p : signed(WA+WB-1 downto 0);
    process(clk, rst)
    begin
        if rising_edge(rst) then
            p <= conv_signed(0, WA+WB, 64);
            en2  <= '0';
            clr2 <= '0';
        elsif rising_edge(clk) then
            p <= ar * br;
            en2  <= rst ? '0' : en1;
            clr2 <= clr1;
        end if;
    end process

    -- etapa 3: acumulador (PREG); clr carga el producto en vez de sumarlo
    process(clk, rst)
    begin
        if rising_edge(rst) then
            acc <= conv_signed(0, WACC, 64);
        elsif rising_edge(clk) then
            if en2 = '1' then
                acc <= (clr2 ? conv_signed(0, WACC, 64) : acc) + p;
            end if;
            val <= rst ? '0' : en2;
        end if;
    end process

end Behavioral;
