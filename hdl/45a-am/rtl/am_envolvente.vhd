-- Detector de envolvente AM en VHDL-2008: el mismo diseño que
-- rtl/am_envolvente.v, ciclo a ciclo.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity am_envolvente is
  generic (
    W  : positive := 16;   -- bits de I y Q
    K  : positive := 10;   -- polo del bloqueador: p = 1 - 2^-K
    F  : positive := 8;    -- bits fraccionarios del bloqueador
    BS : positive := 1);   -- beta = 2^-BS
  port (
    clk     : in  std_logic;
    rst     : in  std_logic;
    val_ent : in  std_logic;
    i_ent   : in  signed(W-1 downto 0);
    q_ent   : in  signed(W-1 downto 0);
    val_sal : out std_logic;
    env_sal : out unsigned(W downto 0);
    audio   : out signed(W+2 downto 0));
end entity;

architecture rtl of am_envolvente is
  constant VW : positive := W + 3 + F;
  signal ai, aq, e, e1 : unsigned(W downto 0) := (others => '0');
  signal v             : signed(VW-1 downto 0) := (others => '0');
  signal v1, v2, v3    : std_logic := '0';
begin
  process (clk)
    variable mx, mn : unsigned(W downto 0);
    variable dif    : signed(W+1 downto 0);
    variable vr     : signed(VW-1 downto 0);
  begin
    if rising_edge(clk) then
      -- etapa 1: valores absolutos
      ai <= unsigned(abs(resize(i_ent, W+1)));
      aq <= unsigned(abs(resize(q_ent, W+1)));
      v1 <= val_ent and not rst;
      -- etapa 2: máximo más mínimo desplazado
      if ai >= aq then
        mx := ai; mn := aq;
      else
        mx := aq; mn := ai;
      end if;
      e  <= mx + shift_right(mn, BS);
      v2 <= v1 and not rst;
      -- etapa 3: bloqueador de continua
      dif := signed(resize(e, W+2)) - signed(resize(e1, W+2));
      if rst = '1' then
        v  <= (others => '0');
        e1 <= (others => '0');
      elsif v2 = '1' then
        v  <= v - shift_right(v, K) + shift_left(resize(dif, VW), F);
        e1 <= e;
      end if;
      v3 <= v2 and not rst;
      -- etapa 4: redondeo y salida
      vr := shift_right(v + to_signed(2**(F-1), VW), F);
      audio   <= vr(W+2 downto 0);
      env_sal <= e1;
      val_sal <= v3 and not rst;
    end if;
  end process;
end architecture;
