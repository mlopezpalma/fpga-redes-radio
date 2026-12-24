-- Producto en coma fija en VHDL-2008: la misma entidad que coma_fija.v.
-- modo: 0 truncar, 1 empates arriba, 2 convergente, 3 lejos de cero.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity coma_fija is
  generic (
    WA : positive := 16; FA : natural := 15;   -- a en Q1.15
    WB : positive := 16; FB : natural := 15;   -- b en Q1.15
    WO : positive := 16; FO : natural := 15);  -- y en Q1.15
  port (
    clk     : in  std_logic;
    rst     : in  std_logic;
    val_ent : in  std_logic;
    a       : in  signed(WA-1 downto 0);
    b       : in  signed(WB-1 downto 0);
    modo    : in  std_logic_vector(1 downto 0);
    sat     : in  std_logic;
    val_sal : out std_logic;
    y       : out signed(WO-1 downto 0);
    desb    : out std_logic);
end entity;

architecture rtl of coma_fija is
  constant WP : positive := WA + WB;
  constant K  : positive := FA + FB - FO;
  constant WS : positive := WP + 1 - K;
  signal ar     : signed(WA-1 downto 0);
  signal br     : signed(WB-1 downto 0);
  signal p      : signed(WP-1 downto 0);
  signal m1, m2 : std_logic_vector(1 downto 0);
  signal s1, s2, v1, v2 : std_logic;
begin
  process (clk)
    variable desv, suma : signed(WP downto 0);
    variable s     : signed(WS-1 downto 0);
    variable medio : signed(WP downto 0);
    variable fuera : boolean;
  begin
    if rising_edge(clk) then
      -- etapa 1: registros de entrada
      ar <= a;  br <= b;  m1 <= modo;  s1 <= sat;
      v1 <= '0' when rst = '1' else val_ent;
      -- etapa 2: producto completo
      p <= ar * br;  m2 <= m1;  s2 <= s1;
      v2 <= '0' when rst = '1' else v1;
      -- etapa 3: redondeo y saturación
      medio := shift_left(to_signed(1, WP + 1), K - 1);
      case m2 is
        when "00"   => desv := (others => '0');
        when "01"   => desv := medio;
        when "10"   => desv := medio - 1 + signed'("0" & p(K));
        when others => desv := medio - signed'("0" & p(WP-1));
      end case;
      suma  := resize(p, WP + 1) + desv;
      s     := suma(WP downto K);
      fuera := s(WS-1 downto WO-1) /= (WS-WO downto 0 => s(WS-1));
      desb  <= '1' when fuera else '0';
      if fuera and s2 = '1' then
        y <= (others => not s(WS-1));     -- máximo o mínimo
        y(WO-1) <= s(WS-1);
      else
        y <= s(WO-1 downto 0);
      end if;
      val_sal <= '0' when rst = '1' else v2;
    end if;
  end process;
end architecture;
