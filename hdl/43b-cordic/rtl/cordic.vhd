-- CORDIC en VHDL-2008: el mismo diseño que rtl/cordic.v, ciclo a ciclo.
-- Las arcotangentes vienen de cordic_atan_pkg.vhd, generado por modelo.py.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cordic_atan_pkg.all;

entity cordic is
  generic (
    W    : positive := 16;   -- bits de x, y y z (2^W = una vuelta)
    ITER : positive := 16;   -- microrrotaciones (etapas)
    G    : positive := 4);   -- bits de guarda internos
  port (
    clk     : in  std_logic;
    rst     : in  std_logic;
    val_ent : in  std_logic;
    x_ent   : in  signed(W-1 downto 0);
    y_ent   : in  signed(W-1 downto 0);
    z_ent   : in  unsigned(W-1 downto 0);
    val_sal : out std_logic;
    x_sal   : out signed(W+1 downto 0);
    y_sal   : out signed(W+1 downto 0);
    z_sal   : out signed(W-1 downto 0));
end entity;

architecture rtl of cordic is
  constant XW : positive := W + 2 + G;
  constant ZW : positive := W + G;
  type xy_t is array (0 to ITER) of signed(XW-1 downto 0);
  type z_t  is array (0 to ITER) of signed(ZW-1 downto 0);
  signal x, y : xy_t;
  signal z    : z_t;
  signal v    : std_logic_vector(0 to ITER);

  -- atan(2^-i) redondeada a ZW bits, como atan_w() en Verilog
  function atan_w(i : natural) return signed is
  begin
    return to_signed((ATAN32(i) + 2**(31 - ZW)) / 2**(32 - ZW), ZW);
  end function;
begin
  process (clk)
    variable xe, ye : signed(XW-1 downto 0);
    variable gira   : std_logic;
  begin
    if rising_edge(clk) then
      -- prerrotación: si los dos bits altos de z difieren, |z| ≥ π/2
      xe   := shift_left(resize(x_ent, XW), G);
      ye   := shift_left(resize(y_ent, XW), G);
      gira := z_ent(W-1) xor z_ent(W-2);
      x(0) <= -xe when gira = '1' else xe;
      y(0) <= -ye when gira = '1' else ye;
      z(0) <= signed((z_ent(W-1) xor gira) & z_ent(W-2 downto 0)
                     & (G-1 downto 0 => '0'));
      v(0) <= '0' when rst = '1' else val_ent;
      -- microrrotaciones
      for i in 0 to ITER-1 loop
        if z(i)(ZW-1) = '1' then           -- z < 0: sentido horario
          x(i+1) <= x(i) + shift_right(y(i), i);
          y(i+1) <= y(i) - shift_right(x(i), i);
          z(i+1) <= z(i) + atan_w(i);
        else                               -- z ≥ 0: sentido antihorario
          x(i+1) <= x(i) - shift_right(y(i), i);
          y(i+1) <= y(i) + shift_right(x(i), i);
          z(i+1) <= z(i) - atan_w(i);
        end if;
        v(i+1) <= '0' when rst = '1' else v(i);
      end loop;
      -- salida: quita los bits de guarda redondeando
      x_sal   <= resize(shift_right(x(ITER) + 2**(G-1), G), W+2);
      y_sal   <= resize(shift_right(y(ITER) + 2**(G-1), G), W+2);
      z_sal   <= resize(shift_right(z(ITER) + 2**(G-1), G), W);
      val_sal <= '0' when rst = '1' else v(ITER);
    end if;
  end process;
end architecture;
