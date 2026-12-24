-- Espectrograma mel logarítmico en flujo (59a), la misma entidad que
-- espectrograma.v: Hann, la FFT de 28a, p = re² + im², 16 bandas mel y
-- log2 de Mitchell. Tablas en tablas_pkg.vhd (las escribe modelo.py).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.tablas_pkg.all;

entity espectrograma is
  port (
    clk, rst : in  std_logic;
    ent_val  : in  std_logic;
    ent_x    : in  signed(15 downto 0);
    sal_val  : out std_logic;
    sal_ini  : out std_logic;
    sal_b    : out unsigned(3 downto 0);
    sal_l    : out unsigned(7 downto 0));
end entity;

architecture rtl of espectrograma is
  signal n      : unsigned(7 downto 0) := (others => '0');
  signal h1     : unsigned(16 downto 0) := (others => '0');
  signal x1, xv : signed(15 downto 0) := (others => '0');
  signal pv     : signed(33 downto 0) := (others => '0');
  signal v1, v2, v3, v4, v5, fin6 : std_logic := '0';
  signal f_val, f_ini : std_logic;
  signal f_k    : unsigned(7 downto 0);
  signal f_re, f_im : signed(15 downto 0);
  signal cr, ci : unsigned(30 downto 0) := (others => '0');
  signal p5     : unsigned(31 downto 0) := (others => '0');
  signal tb4, tb5 : std_logic_vector(6 downto 0) := (others => '0');
  signal e6     : unsigned(35 downto 0) := (others => '0');
  signal b6     : unsigned(3 downto 0) := (others => '0');

  -- log2 de Mitchell en octavos, saturado a 255
  function log2m(v : unsigned(35 downto 0)) return unsigned is
    variable k  : natural range 0 to 35 := 0;
    variable nv : unsigned(35 downto 0);
    variable l  : unsigned(8 downto 0);
  begin
    for i in 1 to 35 loop
      if v(i) = '1' then k := i; end if;
    end loop;
    nv := shift_left(v, 35 - k);
    l  := to_unsigned(k, 6) & nv(34 downto 32);
    if v = 0 then return to_unsigned(0, 8);
    elsif l > 255 then return to_unsigned(255, 8);
    else return l(7 downto 0);
    end if;
  end function;
begin
  u_fft : entity work.fft
    generic map (N => 256, W => 16, ESCALA => -1, INVERSA => 0)
    port map (clk => clk, rst => rst, ent_val => v3, ent_re => xv,
              ent_im => (others => '0'), sal_val => f_val, sal_ini => f_ini,
              sal_k => f_k, sal_re => f_re, sal_im => f_im);

  process (clk)
    variable sr, si : signed(31 downto 0);
  begin
    if rising_edge(clk) then
      -- etapa 1: índice, ventana y muestra
      if rst = '1' then n <= (others => '0');
      elsif ent_val = '1' then n <= n + 1;
      end if;
      h1 <= to_unsigned(HANN(to_integer(n)), 17);
      x1 <= ent_x;
      v1 <= ent_val and not rst;
      -- etapas 2 y 3: producto por la ventana y redondeo
      pv <= x1 * signed('0' & h1);
      v2 <= v1 and not rst;
      xv <= resize(shift_right(pv + 16384, 15), 16);
      v3 <= v2 and not rst;
      -- etapa 4: cuadrados y tabla de bandas
      sr  := f_re * f_re;                 -- hasta 2^30: 31 bits sin signo
      si  := f_im * f_im;
      cr  <= unsigned(sr(30 downto 0));
      ci  <= unsigned(si(30 downto 0));
      tb4 <= BANDAS(to_integer(f_k(6 downto 0)));
      v4  <= f_val and not f_k(7) and not rst;
      -- etapa 5: potencia del bin
      p5  <= resize(cr, 32) + ci;
      tb5 <= tb4;
      v5  <= v4 and tb4(6) and not rst;
      -- etapa 6: acumulador de la banda
      if v5 = '1' then
        e6 <= (e6 and (35 downto 0 => not tb5(5))) + p5;
      end if;
      b6   <= unsigned(tb5(3 downto 0));
      fin6 <= v5 and tb5(4) and not rst;
      -- etapa 7: logaritmo y salida
      sal_val <= fin6 and not rst;
      sal_ini <= fin6 and (b6 ?= 0);
      sal_b   <= b6;
      sal_l   <= log2m(e6);
    end if;
  end process;
end architecture;
