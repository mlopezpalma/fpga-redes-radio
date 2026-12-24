-- Modulador OFDM (48a), VHDL-2008: la misma entidad que rtl/ofdm_tx.v.
-- La IFFT es la de hdl/28a-fft/rtl/ifft64.vhd.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ofdm_tx is
  generic (A  : integer := 16384;        -- I y Q de un dato QPSK: ±A
           AP : integer := 23170);       -- piloto real ±AP (A·√2)
  port (
    clk     : in  std_logic;
    rst     : in  std_logic;
    d       : in  std_logic_vector(1 downto 0);
    pide    : out std_logic;
    sal_val : out std_logic;
    sal_ini : out std_logic;
    sal_re  : out signed(15 downto 0);
    sal_im  : out signed(15 downto 0));
end entity;

architecture rtl of ofdm_tx is
  type memoria is array (0 to 127) of std_logic_vector(31 downto 0);
  signal mem : memoria;
  signal run, carga, nula, pil, x_val : std_logic := '0';
  signal t, r                         : unsigned(6 downto 0) := (others => '0');
  signal k, ar, y_k                   : unsigned(5 downto 0);
  signal x_re, x_im, y_re, y_im       : signed(15 downto 0) := (others => '0');
  signal y_val, y_ini, hw, hr, lee    : std_logic := '0';
  signal v1, i1                       : std_logic := '0';
  signal q : std_logic_vector(31 downto 0) := (others => '0');

  function qpsk(b : std_logic) return signed is
  begin
    if b = '1' then
      return to_signed(-A, 16);
    end if;
    return to_signed(A, 16);
  end function;
begin
  -- etapa 1: subportadora k = t (t < 64) y su valor; t = 64…79, pausa
  k     <= t(5 downto 0);
  carga <= run and not t(6);
  nula  <= '1' when k = 0 or (k >= 27 and k <= 37) else '0';
  pil   <= '1' when k = 7 or k = 21 or k = 43 or k = 57 else '0';
  pide  <= carga and not nula and not pil;

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        run <= '0'; t <= (others => '0'); x_val <= '0';
      else
        run <= '1'; x_val <= carga;
        if run = '1' then
          t <= (others => '0') when t = 79 else t + 1;
        end if;
      end if;
      if nula = '1' then
        x_re <= (others => '0');
      elsif pil = '1' then
        x_re <= to_signed(-AP, 16) when k = 21 else to_signed(AP, 16);
      else
        x_re <= qpsk(d(1));
      end if;
      x_im <= (others => '0') when (nula or pil) = '1' else qpsk(d(0));
    end if;
  end process;

  -- etapa 2: IFFT de 64 puntos
  u_ifft : entity work.ifft64
    port map (clk => clk, rst => rst, ent_val => x_val, ent_re => x_re,
              ent_im => x_im, sal_val => y_val, sal_ini => y_ini, sal_k => y_k,
              sal_re => y_re, sal_im => y_im);

  -- etapa 3: doble memoria; prefijo (48…63) y después 0…63
  ar <= r(5 downto 0) + 48 when r < 16 else r(5 downto 0) - 16;
  process (clk)
  begin
    if rising_edge(clk) then
      if y_val = '1' then
        mem(to_integer(unsigned'(hw & y_k))) <=
          std_logic_vector(y_re) & std_logic_vector(y_im);
      end if;
      q  <= mem(to_integer(unsigned'(hr & ar)));
      v1 <= lee;
      i1 <= lee when r = 0 else '0';
      if rst = '1' then
        hw <= '0'; hr <= '0'; lee <= '0'; r <= (others => '0'); v1 <= '0';
      elsif y_val = '1' and y_k = 63 then
        hw <= not hw; hr <= hw; lee <= '1'; r <= (others => '0');
      elsif lee = '1' then
        r <= r + 1;
        if r = 79 then
          lee <= '0';
        end if;
      end if;
    end if;
  end process;

  -- etapa 4: registro de salida
  process (clk)
  begin
    if rising_edge(clk) then
      sal_val <= '0' when rst = '1' else v1;
      sal_ini <= '0' when rst = '1' else i1;
      sal_re  <= signed(q(31 downto 16));
      sal_im  <= signed(q(15 downto 0));
    end if;
  end process;
end architecture;
