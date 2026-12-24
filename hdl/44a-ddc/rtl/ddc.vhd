-- DDC (44a), VHDL-2008: la misma entidad que ddc.v, con las entidades VHDL de
-- 43a-nco, 29a-cic y 26a-fir (se compilan antes que este fichero).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ddc is
  generic (
    WX   : positive := 12;              -- bits del ADC
    WM   : positive := 18;              -- bits de I y Q tras el mezclador
    R    : positive := 16;              -- diezmado del CIC
    NC   : positive := 4;               -- etapas del CIC
    NF   : positive := 21;              -- tomas del compensador
    WA   : positive := 36;              -- bits de las sumas del FIR
    COEF : string   := "ddc_comp.hex");
  port (
    clk   : in  std_logic;
    rst   : in  std_logic;
    fcw   : in  std_logic_vector(31 downto 0);
    x     : in  signed(WX-1 downto 0);
    y_i   : out signed(WM-1 downto 0);
    y_q   : out signed(WM-1 downto 0);
    y_val : out std_logic);
end entity;

architecture rtl of ddc is
  constant S : natural := WX + 15 - WM;
  type retardo_t is array (0 to 3) of signed(WX-1 downto 0);
  signal seno, coseno     : signed(15 downto 0);
  signal xd               : retardo_t;
  signal v                : std_logic_vector(5 downto 0) := (others => '0');
  signal pi, pq           : signed(WX+15 downto 0);
  signal mi, mq           : signed(WM-1 downto 0);
  signal ci, cq, fi, fq   : signed(WM-1 downto 0);
  signal c_val, c_val_q   : std_logic;
  signal f_val, f_val_q   : std_logic;
  signal par              : std_logic := '0';
begin
  u_nco : entity work.nco generic map (N => 32, P => 12, A => 16)
    port map (clk => clk, rst => rst, fcw => fcw, seno => seno, coseno => coseno);

  process (clk)
    constant RND : signed(WX+16 downto 0) := shift_left(to_signed(1, WX+17), S-1);
  begin
    if rising_edge(clk) then
      xd <= x & xd(0 to 2);                      -- xd(3): la x de hace 3 flancos
      v  <= (others => '0') when rst = '1' else v(4 downto 0) & '1';
      pi <= xd(3) * coseno;                      -- mezclador: dos DSP
      pq <= xd(3) * seno;
      mi <= resize(shift_right(resize(pi, WX+17) + RND, S), WM);
      mq <= resize(shift_right(-resize(pq, WX+17) + RND, S), WM);
    end if;
  end process;

  u_cic_i : entity work.cic_dec
    generic map (R => R, N => NC, M => 1, WIN => WM, WOUT => WM)
    port map (clk => clk, rst => rst, x => mi, x_val => v(5),
              y => ci, y_val => c_val);
  u_cic_q : entity work.cic_dec
    generic map (R => R, N => NC, M => 1, WIN => WM, WOUT => WM)
    port map (clk => clk, rst => rst, x => mq, x_val => v(5),
              y => cq, y_val => c_val_q);

  u_fir_i : entity work.fir_ts
    generic map (N => NF, WX => WM, WC => 18, FRAC => 17, WA => WA, WO => WM,
                 SIMETRICO => 1, COEF => COEF)
    port map (clk => clk, rst => rst, x => ci, x_val => c_val,
              y => fi, y_val => f_val);
  u_fir_q : entity work.fir_ts
    generic map (N => NF, WX => WM, WC => 18, FRAC => 17, WA => WA, WO => WM,
                 SIMETRICO => 1, COEF => COEF)
    port map (clk => clk, rst => rst, x => cq, x_val => c_val,
              y => fq, y_val => f_val_q);

  process (clk)                                  -- ↓2: la segunda de cada par
  begin
    if rising_edge(clk) then
      if rst = '1' then
        par <= '0';
      elsif f_val = '1' then
        par <= not par;
      end if;
      y_val <= (not rst) and f_val and par;
      if f_val = '1' and par = '1' then
        y_i <= fi;
        y_q <= fq;
      end if;
    end if;
  end process;
end architecture;
