-- Modulador QPSK con filtro de raíz de coseno alzado (46a), VHDL-2008.
-- La misma entidad que rtl/mod_qpsk.v; el FIR es el de hdl/26a-fir/rtl/fir_ts.vhd.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mod_qpsk is
  generic (L : positive := 4);           -- muestras por símbolo
  port (
    clk    : in  std_logic;
    rst    : in  std_logic;
    d      : in  std_logic_vector(1 downto 0);
    pide   : out std_logic;
    i      : out signed(15 downto 0);
    q      : out signed(15 downto 0);
    iq_val : out std_logic);
end entity;

architecture rtl of mod_qpsk is
  signal run, xv, toma : std_logic := '0';
  signal ph            : natural range 0 to L-1 := 0;
  signal xi, xq        : signed(1 downto 0) := (others => '0');

  function mapa(b : std_logic) return signed is
  begin
    if b = '1' then
      return to_signed(-1, 2);
    end if;
    return to_signed(1, 2);
  end function;
begin
  toma <= run when ph = 0 else '0';
  pide <= toma;

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        run <= '0'; ph <= 0; xv <= '0';
      else
        run <= '1'; xv <= run;
        if run = '1' then
          ph <= 0 when ph = L-1 else ph + 1;
        end if;
      end if;
      -- mapeo Gray en el ciclo del símbolo; ceros en los L-1 siguientes
      xi <= mapa(d(1)) when toma = '1' else (others => '0');
      xq <= mapa(d(0)) when toma = '1' else (others => '0');
    end if;
  end process;

  u_i : entity work.fir_ts
    generic map (N => 25, WX => 2, WC => 18, FRAC => 4, WA => 21, WO => 16,
                 SIMETRICO => 1, COEF => "rrc_tx.hex")
    port map (clk => clk, rst => rst, x => xi, x_val => xv, y => i, y_val => iq_val);
  u_q : entity work.fir_ts
    generic map (N => 25, WX => 2, WC => 18, FRAC => 4, WA => 21, WO => 16,
                 SIMETRICO => 1, COEF => "rrc_tx.hex")
    port map (clk => clk, rst => rst, x => xq, x_val => xv, y => q, y_val => open);
end architecture;
