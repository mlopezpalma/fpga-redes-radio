library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mac is
  Generic (
    WA   : natural := 16;  -- bits de a (con signo)
    WB   : natural := 16;  -- bits de b (con signo)
    WACC : natural := 40   -- bits del acumulador: WA + WB + bits de guarda
  );
  Port (
    clk     : in  std_logic;
    rst     : in  std_logic;
    en      : in  std_logic;   -- hay una pareja (a, b) válida
    clr     : in  std_logic;   -- primera pareja de una suma nueva
    a       : in  signed(WA-1 downto 0);
    b       : in  signed(WB-1 downto 0);
    acc     : out signed(WACC-1 downto 0);
    val     : out std_logic
  );
end mac;

architecture Behavioral of mac is

  -- etapa 1: registros de entrada (AREG y BREG del DSP)
  signal ar : signed(WA-1 downto 0);
  signal br : signed(WB-1 downto 0);
  signal en1 : std_logic;
  signal clr1 : std_logic;

  -- etapa 2: producto de WA + WB bits (MREG)
  signal p : signed(WA+WB-1 downto 0);
  signal en2 : std_logic;
  signal clr2 : std_logic;

begin

  -- etapa 1: registros de entrada
  process(clk)
  begin
    if rising_edge(clk) then
      ar <= a;
      br <= b;
      en1 <= rst = '0' and en;  -- asignación condicional
      clr1 <= clr;
    end if;
  end process;

  -- etapa 2: producto
  process(clk)
  begin
    if rising_edge(clk) then
      p <= ar * br;
      en2 <= rst = '0' and en1;  -- asignación condicional
      clr2 <= clr1;
    end if;
  end process;

  -- etapa 3: acumulador
  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        acc <= (others => '0');
      elsif en2 = '1' then
        if clr2 = '1' then
          acc <= to_signed(0, WACC);
        else
          acc <= acc + p;
        end if;
      end if;
      val <= rst = '0' and en2;  -- asignación condicional
    end if;
  end process;

end Behavioral;
