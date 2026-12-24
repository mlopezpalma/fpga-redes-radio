library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity producto_q is
  generic (
    W : natural := 16;  -- bits de a, b e y (con signo)
    F : natural := 15   -- bits fraccionarios
  );
  port (
    clk     : in std_logic;  -- reloj
    rst     : in std_logic;  -- reset síncrono
    a       : in signed(W-1 downto -W+1);  -- multiplicando A (con signo)
    b       : in signed(W-1 downto -W+1);  -- multiplicando B (con signo)
    y       : out signed(W-1 downto -W+1)  -- resultado
  );
end producto_q;

architecture Behavioral of producto_q is

  signal p : signed(2 * W - 1 downto -2 * W + 1);  -- producto exacto de 2W bits, con 2F fraccionarios

begin

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        p <= (others => '0');
      else
        p <= a * b;
      end if;
    end if;
  end process;

  -- etapa 2: redondeo al par al quitar F bits: suma 2^(F-1) - 1 más el bit que se queda; con empate exacto solo sube si ese bit es 1
  signal mitad : signed(2 * W downto -2 * W + 1);
  signal r     : signed(2 * W downto -2 * W + 1);
  signal q     : signed(W-1 downto -W+1);

  process (p, F)
    variable tmp_mitad : integer;
    variable tmp_r     : integer;
  begin
    if p(F) = '0' then
      mitad <= p - (1 << (F - 1)) + 1;
      r     <= p + mitad;
      q     <= signed(r(W-1 downto -(W-1)));
    else
      tmp_mitad := to_integer(p(F));
      tmp_r     := to_integer(p) + tmp_mitad;
      if tmp_r > (2 ** W - 1) then
        r     <= (2 ** W - 1);
        q     <= (2 ** W - 1)(W-1 downto -(W-1));
      elsif tmp_r < (-2 ** W) then
        r     <= (-2 ** W);
        q     <= (-2 ** W)(W-1 downto -(W-1));
      else
        r     <= signed(to_unsigned(tmp_r, 2 * W + 1));
        q     <= signed(r(W-1 downto -(W-1)));
      end if;
    end if;
  end process;

  -- saturación
  signal MAX : signed(W-1 downto -W+1);
  signal MIN : signed(W-1 downto -W+1);

begin

  -- Redefinir MAX y MIN como constantes
  MAX <= (others => '0') & (others => '1');
  MIN <= (others => '1') & (others => '0');

  process (rst, q)
    variable tmp_q : integer;
  begin
    if rst = '1' then
      y <= (others => '0');
    elsif q > MAX or q < MIN then
      y <= MAX when q > MAX else MIN;
    else
      y <= signed(q(W-1 downto -(W-1)));
    end if;
  end process;

end Behavioral;
