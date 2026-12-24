-- FFT radix-2 en flujo en VHDL-2008: el mismo diseño que rtl/fft.v, ciclo a ciclo.
-- Los giros se calculan al elaborar con ieee.math_real, como en modelo.py.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Línea de retardo de D muestras: registros si D < 8; si no, RAM de D - 1 y un
-- registro a su salida, que saca la lectura de la BRAM del lazo de la mariposa.
entity fft_retardo is
  generic (A : positive := 32; D : positive := 4);
  port (clk, rst, ce : in std_logic;
        din  : in  std_logic_vector(A-1 downto 0);
        dout : out std_logic_vector(A-1 downto 0));
end entity;

architecture rtl of fft_retardo is
begin
  desp : if D < 8 generate
    type reg_t is array (0 to D-1) of std_logic_vector(A-1 downto 0);
    signal r : reg_t := (others => (others => '0'));
  begin
    process (clk) begin
      if rising_edge(clk) and ce = '1' then
        r(0) <= din;
        for j in 1 to D-1 loop r(j) <= r(j-1); end loop;
      end if;
    end process;
    dout <= r(D-1);
  else generate
    constant M : positive := D - 1;
    type mem_t is array (0 to M-1) of std_logic_vector(A-1 downto 0);
    signal mem    : mem_t := (others => (others => '0'));
    signal pe     : natural range 0 to M-1 := 0;
    signal ql, q2 : std_logic_vector(A-1 downto 0) := (others => '0');
  begin
    process (clk)
      variable pl : natural range 0 to M-1;
    begin
      if rising_edge(clk) then
        if pe = M - 1 then pl := 0; else pl := pe + 1; end if;   -- la siguiente
        if ce = '1' then
          mem(pe) <= din;
          ql <= mem(pl);                      -- escrita hace M - 1 muestras
          q2 <= ql;                           -- registro de salida
          pe <= pl;
        end if;
        if rst = '1' then pe <= 0; end if;
      end if;
    end process;
    dout <= q2;
  end generate;
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

-- Etapa ET: mariposa con retardo de D = N/2^(ET+1) y producto por W_M^k (M = 2D).
entity fft_etapa is
  generic (N : positive := 256; ET : natural := 0; W : positive := 16;
           ESC : natural := 1);
  port (clk, rst, ce : in std_logic;
        c      : in  unsigned;                    -- índice de la muestra de entrada
        xr, xi : in  signed(W-1 downto 0);
        yr, yi : out signed(W-1 downto 0));       -- 3 ciclos después, índice c - D
end entity;

architecture rtl of fft_etapa is
  constant S : natural := integer(ceil(log2(real(N))));
  constant D : positive := N / 2**(ET + 1);
  constant M : positive := 2 * D;
  constant T : positive := 18;
  type rom_t is array (0 to D-1) of signed(2*T-1 downto 0);

  function hace_giros return rom_t is      -- {re, im} de W_M^k, escala 2^16
    variable r : rom_t;
    constant E : real := real(2**(T-2));
    variable a : real;
  begin
    for k in 0 to D-1 loop
      a := 2.0 * MATH_PI * real(k) / real(M);
      r(k) := to_signed(integer(round(E * cos(a))), T)
           & to_signed(integer(round(-E * sin(a))), T);
    end loop;
    return r;
  end function;
  constant ROM : rom_t := hace_giros;

  function sat(v : signed) return signed is
  begin
    if v > 2**(W-1) - 1 then return to_signed(2**(W-1) - 1, W);
    elsif v < -2**(W-1) then return to_signed(-2**(W-1), W);
    else return resize(v, W);
    end if;
  end function;
  function mitad(v : signed) return signed is   -- v/2 al par
  begin
    return shift_right(v, 1) + ("0" & (v(0) and v(1)));
  end function;
  function bf(v : signed) return signed is       -- escala opcional y saturación
  begin
    if ESC = 1 then return sat(mitad(v)); else return sat(v); end if;
  end function;

  signal seg   : std_logic;
  signal k   : natural range 0 to N-1;   -- 0 to D-1 rompe ghdl --synth si D = 1
  signal dr, di, ur, ui, lr, li : signed(W-1 downto 0);
  signal sr, si, fr, fi : signed(W downto 0);
  signal ur1, ui1 : signed(W-1 downto 0) := (others => '0');
  signal dl, dq : std_logic_vector(2*W-1 downto 0);
begin
  seg  <= c(c'high - ET);                -- 1: segunda mitad del bloque de M
  k  <= to_integer(c) mod D;
  dr <= signed(dq(2*W-1 downto W));
  di <= signed(dq(W-1 downto 0));
  -- mariposa: d es la muestra a, la entrada x es la b
  sr <= resize(dr, W+1) + xr;
  si <= resize(di, W+1) + xi;
  fr <= resize(dr, W+1) - xr;
  fi <= resize(di, W+1) - xi;
  ur <= bf(sr) when seg = '1' else dr;
  ui <= bf(si) when seg = '1' else di;
  lr <= bf(fr) when seg = '1' else xr;
  li <= bf(fi) when seg = '1' else xi;
  dl <= std_logic_vector(lr) & std_logic_vector(li);

  ret : entity work.fft_retardo generic map (A => 2*W, D => D)
    port map (clk => clk, rst => rst, ce => ce,
              din => dl, dout => dq);

  process (clk) begin
    if rising_edge(clk) and ce = '1' then
      ur1 <= ur;
      ui1 <= ui;
    end if;
  end process;

  trivial : if M <= 4 generate                  -- W_2^0 = 1, W_4^1 = -j
    signal j1 : std_logic := '0';
    signal vr2, vi2 : signed(W-1 downto 0) := (others => '0');
  begin
    process (clk) begin
      if rising_edge(clk) and ce = '1' then
        j1  <= '1' when M = 4 and seg = '0' and k mod 2 = 1 else '0';
        vr2 <= ui1 when j1 = '1' else ur1;
        vi2 <= sat(-resize(ur1, W+1)) when j1 = '1' else ui1;
        yr  <= vr2;
        yi  <= vi2;
      end if;
    end process;
  else generate
    signal w1 : signed(2*T-1 downto 0) := (others => '0');
    signal p1, p2, p3, p4 : signed(W+T-1 downto 0) := (others => '0');
    signal pr, pi : signed(W+T downto 0);
  begin
    pr <= resize(p1, W+T+1) - p2;
    pi <= resize(p3, W+T+1) + p4;
    process (clk) begin
      if rising_edge(clk) and ce = '1' then
        w1 <= ROM(0) when seg = '1' else ROM(k);    -- en la suma, W^0 = 1
        p1 <= ur1 * w1(2*T-1 downto T);  p2 <= ui1 * w1(T-1 downto 0);
        p3 <= ur1 * w1(T-1 downto 0);    p4 <= ui1 * w1(2*T-1 downto T);
        yr <= sat(shift_right(pr + 2**(T-3), T-2));
        yi <= sat(shift_right(pi + 2**(T-3), T-2));
      end if;
    end process;
  end generate;
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity fft is
  generic (
    N       : positive := 256;   -- puntos: potencia de 2, de 8 a 4096
    W       : positive := 16;    -- bits de cada componente, con signo
    ESCALA  : integer  := -1;    -- bit s = 1: la etapa s divide entre 2 (-1: todas)
    INVERSA : natural  := 0);    -- 1: transformada inversa
  port (
    clk, rst         : in  std_logic;
    ent_val          : in  std_logic;            -- muestra válida: avanza el cauce
    ent_re, ent_im   : in  signed(W-1 downto 0);
    sal_val, sal_ini : out std_logic;            -- sal_ini: bin 0 de una trama
    sal_k            : out unsigned(integer(ceil(log2(real(N)))) - 1 downto 0);
    sal_re, sal_im   : out signed(W-1 downto 0));
end entity;

architecture rtl of fft is
  constant S   : natural := integer(ceil(log2(real(N))));
  constant OFS : natural := N + 3 * S;           -- retardo de la última etapa
  constant LAT : natural := 2 * N + 3 * S + 1;   -- de la muestra n a su bin n
  type dato_t is array (0 to S) of signed(W-1 downto 0);
  type mem_t is array (0 to N-1) of std_logic_vector(2*W-1 downto 0);
  signal xr, xi : dato_t := (others => (others => '0'));
  signal ce     : std_logic;
  signal cnt    : unsigned(S downto 0) := (others => '0');
  signal llenado : natural range 0 to LAT := 0;
  signal p      : unsigned(S downto 0);
  signal dir    : natural range 0 to N-1;
  signal mem    : mem_t := (others => (others => '0'));
  signal q, wd  : std_logic_vector(2*W-1 downto 0) := (others => '0');
  signal wa     : natural range 0 to N-1 := 0;
  signal lleno, inicio : std_logic;

  function esc(e : natural) return natural is
  begin
    if ESCALA < 0 then return 1; else return (ESCALA / 2**e) mod 2; end if;
  end function;
  function invierte(v : unsigned) return unsigned is
    variable r : unsigned(v'length-1 downto 0);
  begin
    for b in 0 to v'length-1 loop r(b) := v(v'length-1-b); end loop;
    return r;
  end function;
begin
  ce <= ent_val;
  lleno  <= '1' when llenado = LAT else '0';
  inicio <= '1' when to_integer(cnt(S-1 downto 0)) = LAT mod N else '0';

  process (clk) begin
    if rising_edge(clk) and ce = '1' then        -- la inversa intercambia re e im
      xr(0) <= ent_im when INVERSA = 1 else ent_re;
      xi(0) <= ent_re when INVERSA = 1 else ent_im;
    end if;
  end process;

  etapas : for e in 0 to S-1 generate
    constant OFF : natural := (1 + 3 * e + N - N / 2**e) mod (2 * N);
    signal c : unsigned(S-1 downto 0);
  begin
    c <= resize(cnt - OFF, S);
    u : entity work.fft_etapa generic map (N => N, ET => e, W => W, ESC => esc(e))
      port map (clk => clk, rst => rst, ce => ce, c => c, xr => xr(e), xi => xi(e),
                yr => xr(e+1), yi => xi(e+1));
  end generate;

  -- reordenación: una RAM de N; las tramas alternan dirección natural e invertida
  p   <= cnt - (OFS mod (2 * N));
  dir <= to_integer(invierte(p(S-1 downto 0))) when p(S) = '1'
         else to_integer(p(S-1 downto 0));
  process (clk) begin
    if rising_edge(clk) and ce = '1' then
      q  <= mem(dir);                            -- lee el dato de la trama anterior
      wa <= dir;
      wd <= std_logic_vector(xr(S)) & std_logic_vector(xi(S));
      mem(wa) <= wd;                 -- y escribe en su sitio un ciclo después
    end if;
  end process;

  process (clk) begin
    if rising_edge(clk) then
      if rst = '1' then
        cnt     <= (others => '0');
        llenado <= 0;
        sal_val <= '0';
        sal_ini <= '0';
      else
        sal_val <= ce and lleno;
        sal_ini <= ce and lleno and inicio;
        if ce = '1' then
          cnt <= cnt + 1;
          if llenado /= LAT then llenado <= llenado + 1; end if;
          sal_k  <= resize(cnt - (LAT mod (2 * N)), S);
          sal_re <= signed(q(W-1 downto 0)) when INVERSA = 1
                    else signed(q(2*W-1 downto W));
          sal_im <= signed(q(2*W-1 downto W)) when INVERSA = 1
                    else signed(q(W-1 downto 0));
        end if;
      end if;
    end if;
  end process;
end architecture;
