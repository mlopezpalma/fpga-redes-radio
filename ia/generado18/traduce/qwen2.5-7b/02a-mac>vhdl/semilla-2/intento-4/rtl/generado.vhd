library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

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
        val : out std_logic  -- acc incluye una pareja nueva
    );
end entity mac;

architecture Behavioral of mac is
    signal ar, br : signed(WA-1 downto 0);
    signal p      : signed(WA+WB-1 downto 0);
    signal en1, clr1, en2, clr2 : std_logic;
begin

    -- etapa 1: registros de entrada (AREG y BREG del DSP)
    process(clk)
    begin
        if rising_edge(clk) then
            ar <= a;
            br <= b;
            en1  <= rst ? '0' : en;  -- Actualización del en1
            clr1 <= clr;             -- Actualización del clr1
        end if;
    end process;

    -- etapa 2: producto de WA + WB bits (MREG)
    process(clk)
    begin
        if rising_edge(clk) then
            p    <= ar * br;
            en2  <= rst ? '0' : en1;  -- Actualización del en2
            clr2 <= clr1;              -- Actualización del clr2
        end if;
    end process;

    -- etapa 3: acumulador (PREG); clr carga el producto en vez de sumarlo
    process(clk)
    begin
        if rising_edge(clk) then
            if rst then
                acc <= to_signed(0, WACC);
            elsif en2 then
                acc <= (clr2 ? (to_signed(0, WACC)) : (acc + p));
            end if;
            val <= not rst and en2;  -- Actualización de la salida val
        end if;
    end process;

end architecture Behavioral;
