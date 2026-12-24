-- Mezclador IQ en VHDL-2008: la misma entidad y el mismo ciclo a ciclo
-- que rtl/mezclador_iq.v, con el NCO de 43a (rtl/nco.vhd de su carpeta).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mezclador_iq is
  generic (W : positive := 12);          -- bits de la muestra del ADC
  port (
    clk : in  std_logic;
    rst : in  std_logic;
    fcw : in  std_logic_vector(31 downto 0);
    x   : in  signed(W-1 downto 0);
    i   : out signed(W downto 0);
    q   : out signed(W downto 0));
end entity;

architecture rtl of mezclador_iq is
  constant A : positive := 16;           -- bits del seno y el coseno
  constant R : positive := A - 1;        -- bits que se quitan al redondear
  constant MEDIO : signed(W+A downto 0) := shift_left(to_signed(1, W+A+1), R-1);
  signal seno, coseno : signed(A-1 downto 0);
  signal xd1, xd2, xd3, xd4 : signed(W-1 downto 0);
  signal pi, pq : signed(W+A-1 downto 0);
begin
  lo : entity work.nco
    generic map (N => 32, P => 12, A => A)
    port map (clk => clk, rst => rst, fcw => fcw, seno => seno, coseno => coseno);

  process (clk)
    variable ri, rq : signed(W+A downto 0);
  begin
    if rising_edge(clk) then
      xd1 <= x;  xd2 <= xd1;  xd3 <= xd2;  xd4 <= xd3;   -- espera al NCO
      pi <= xd4 * coseno;                                  -- dos DSP
      pq <= xd4 * seno;
      ri := resize(pi, W+A+1) + MEDIO;                     -- redondeo
      rq := MEDIO - resize(pq, W+A+1);
      i <= resize(shift_right(ri, R), W+1);
      q <= resize(shift_right(rq, R), W+1);
    end if;
  end process;
end architecture;
