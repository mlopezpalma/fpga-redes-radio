-- 49a-lvds-iq: desentramado del bus LVDS de recepción del AD9361 (UG-570).
-- La misma entidad y el mismo comportamiento ciclo a ciclo que lvds_iq.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity lvds_iq is
  port (
    clk, rst, modo2r : in  std_logic;
    d_r, d_f         : in  std_logic_vector(5 downto 0);
    fr_r, fr_f       : in  std_logic;
    i0, q0, i1, q1   : out signed(11 downto 0);
    val, err, eng    : out std_logic
  );
end entity;

architecture rtl of lvds_iq is
  signal r_r, r_f, p_f, a, b, im, qm : std_logic_vector(5 downto 0);
  signal r_frr, r_frf, p_frf         : std_logic;
  signal fase, pv, fa, fb, fb_ant    : std_logic := '0';
  signal pos                         : unsigned(1 downto 0);
  signal eng_r, buena                : std_logic;
  signal ti0, tq0                    : signed(11 downto 0);
begin
  eng <= eng_r;

  -- etapa 1: entradas registradas y la palabra de bajada anterior
  e1 : process (clk) begin
    if rising_edge(clk) then
      r_r <= d_r;  r_f <= d_f;  r_frr <= fr_r;  r_frf <= fr_f;
      p_f <= r_f;  p_frf <= r_frf;
    end if;
  end process;

  -- etapa 2: par alineado según la fase
  e2 : process (clk)
    variable sa, sb : std_logic_vector(5 downto 0);
    variable sfa, sfb : std_logic;
  begin
    if rising_edge(clk) then
      if fase = '1' then
        sa := p_f;  sb := r_r;  sfa := p_frf;  sfb := r_frr;
      else
        sa := r_r;  sb := r_f;  sfa := r_frr;  sfb := r_frf;
      end if;
      if rst = '1' then
        fase <= '0';  pv <= '0';  fa <= '0';  fb <= '0';  fb_ant <= '0';
      else
        a <= sa;  b <= sb;  fa <= sfa;  fb <= sfb;
        pv <= '1';
        if pv = '1' then fb_ant <= fb; end if;
        if sfb = '1' and sfa = '0' then fase <= not fase; end if;
      end if;
    end if;
  end process;

  -- etapa 3: posición en la trama, ensamblado de 12 bits y comprobación
  e3 : process (clk)
    variable inicio, esp, ok, n_eng, n_buena : std_logic;
    variable p, ult : unsigned(1 downto 0);
    variable xi, xq : signed(11 downto 0);
  begin
    if rising_edge(clk) then
      inicio := fa and not fb_ant;
      p := "00" when inicio = '1' else pos;
      ult := "11" when modo2r = '1' else "01";
      esp := '1' when p = 0 or (modo2r = '1' and p = 1) else '0';
      ok := '1' when fa = esp and fb = esp else '0';
      if inicio = '1' then
        n_eng := '1';  n_buena := ok;
      elsif eng_r = '1' then
        n_eng := ok;   n_buena := buena and ok;
      else
        n_eng := '0';  n_buena := buena;
      end if;
      xi := signed(im & a);
      xq := signed(qm & b);
      if rst = '1' then
        pos <= "00";  eng_r <= '0';  buena <= '0';  val <= '0';  err <= '0';
        im <= (others => '0');  qm <= (others => '0');
        ti0 <= (others => '0');  tq0 <= (others => '0');
        i0 <= (others => '0');  q0 <= (others => '0');
        i1 <= (others => '0');  q1 <= (others => '0');
      else
        val <= '0';
        err <= '0';
        if pv = '1' then
          eng_r <= n_eng;
          buena <= n_buena;
          if inicio = '1' then
            err <= '1' when eng_r = '1' and pos /= 0 else '0';
          else
            err <= eng_r and not ok;
          end if;
          pos <= "00" when p = ult else p + 1;
          if p(0) = '0' then
            im <= a;  qm <= b;
          elsif p = 1 and modo2r = '1' then
            ti0 <= xi;  tq0 <= xq;
          elsif p = ult then
            if modo2r = '1' then
              i0 <= ti0;  q0 <= tq0;  i1 <= xi;  q1 <= xq;
            else
              i0 <= xi;  q0 <= xq;
            end if;
            val <= n_eng and n_buena;
          end if;
        end if;
      end if;
    end if;
  end process;
end architecture;
