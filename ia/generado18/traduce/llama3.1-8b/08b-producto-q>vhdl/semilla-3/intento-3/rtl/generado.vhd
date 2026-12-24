library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity producto_q is
  Generic (
    W : natural := 16;  -- bits de a, b e y (con signo)
    F : natural := 15   -- bits fraccionarios
  );
  Port (
    clk      : in STD_LOGIC;
    rst      : in STD_LOGIC;
    a        : in signed(W-1 downto -W+1);
    b        : in signed(W-1 downto -W+1);
    y        : out signed(W-1 downto -W+1)
  );
end producto_q;

architecture Behavioral of producto_q is
  signal p : signed(2*W-1 downto -2*W+1);  -- producto exacto de 2W bits, con 2F fraccionarios (un DSP)
begin

  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        p <= to_signed(0, p'length);
      else
        p <= a * b;
      end if;
    end if;
  end process;

  -- etapa 2: redondeo al par al quitar F bits: suma 2^(F-1) - 1 más el bit que se queda; con empate exacto solo sube si ese bit es 1
  signal mitad : signed(2*W downto -2*W);
  signal r     : signed(2*W downto -2*W);

  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        y <= to_signed(0, y'length);
      else
        mitad <= (signed(1) <<< (F - 1)) - signed(1) + p(F);
        r     <= p + mitad;
        if r(2*W-F downto 2*W) > to_signed((1 <<< (W-1)), r'length) then  -- saturación
          y <= to_signed((1 <<< (W-1)), y'length);
        elsif r(2*W-F downto 2*W) < -to_signed((1 <<< (W-1)), r'length) then
          y <= -to_signed((1 <<< (W-1)), y'length);
        else
          y <= r(W-1 downto -W+1);
        end if;
      end if;
    end if;
  end process;

end Behavioral;
