-- MAC en VHDL-2008: la misma entidad y el mismo comportamiento ciclo a
-- ciclo que rtl/mac.v (tres etapas: entrada, producto y acumulador).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mac is
  generic (
    WA   : positive := 16;   -- bits de a (con signo)
    WB   : positive := 16;   -- bits de b (con signo)
    WACC : positive := 40);  -- bits del acumulador
  port (
    clk : in  std_logic;
    rst : in  std_logic;
    en  : in  std_logic;
    clr : in  std_logic;
    a   : in  signed(WA-1 downto 0);
    b   : in  signed(WB-1 downto 0);
    acc : out signed(WACC-1 downto 0);
    val : out std_logic);
end entity;

architecture rtl of mac is
  signal ar        : signed(WA-1 downto 0);
  signal br        : signed(WB-1 downto 0);
  signal p         : signed(WA+WB-1 downto 0);
  signal s         : signed(WACC-1 downto 0) := (others => '0');
  signal en1, en2  : std_logic := '0';
  signal clr1, clr2: std_logic;
begin
  process (clk)
  begin
    if rising_edge(clk) then
      -- etapa 1: registros de entrada
      ar   <= a;
      br   <= b;
      en1  <= '0' when rst = '1' else en;
      clr1 <= clr;
      -- etapa 2: producto
      p    <= ar * br;
      en2  <= '0' when rst = '1' else en1;
      clr2 <= clr1;
      -- etapa 3: acumulador
      if rst = '1' then
        s <= (others => '0');
      elsif en2 = '1' then
        if clr2 = '1' then
          s <= resize(p, WACC);
        else
          s <= s + resize(p, WACC);
        end if;
      end if;
      val <= '0' when rst = '1' else en2;
    end if;
  end process;
  acc <= s;
end architecture;
