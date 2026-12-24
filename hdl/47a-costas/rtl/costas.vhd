-- Lazo de Costas en VHDL-2008: la misma entidad y el mismo comportamiento
-- ciclo a ciclo que rtl/costas.v, con el NCO de hdl/43a-nco/rtl/nco.vhd.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity costas is
  generic (
    W  : positive := 12;   -- bits de la entrada I y Q (con signo)
    GP : natural  := 14;   -- ganancia proporcional: err·2^GP
    GI : natural  := 8);   -- ganancia integral: err·2^GI
  port (
    clk   : in  std_logic;
    rst   : in  std_logic;
    qpsk  : in  std_logic;                   -- 0: BPSK; 1: QPSK
    fcw0  : in  std_logic_vector(31 downto 0);
    ent_i : in  signed(W-1 downto 0);
    ent_q : in  signed(W-1 downto 0);
    sal_i : out signed(W downto 0);
    sal_q : out signed(W downto 0);
    err   : out signed(W+1 downto 0);
    frec  : out signed(31 downto 0));
end entity;

architecture rtl of costas is
  constant N : positive := 32;
  constant P : positive := 12;
  constant A : positive := 16;
  signal fcw_r            : std_logic_vector(N-1 downto 0);
  signal seno, coseno     : signed(A-1 downto 0);
  signal pii, pqs, pqc, pis : signed(W+A-1 downto 0);
  signal yi, yq           : signed(W downto 0);
  signal e                : signed(W+1 downto 0);
  signal integ            : signed(N-1 downto 0);
begin
  u_nco : entity work.nco
    generic map (N => N, P => P, A => A)
    port map (clk => clk, rst => rst, fcw => fcw_r,
              seno => seno, coseno => coseno);

  process (clk)
    variable si, sq : signed(W+A downto 0);
    variable ds, dq : signed(W+1 downto 0);
  begin
    if rising_edge(clk) then
      if rst = '1' then
        pii <= (others => '0');  pqs <= (others => '0');
        pqc <= (others => '0');  pis <= (others => '0');
        yi <= (others => '0');   yq <= (others => '0');
        e <= (others => '0');    integ <= (others => '0');
        fcw_r <= (others => '0');
      else
        -- mezclador: productos y sumas divididas entre 2^(A-1)
        pii <= ent_i * coseno;  pqs <= ent_q * seno;
        pqc <= ent_q * coseno;  pis <= ent_i * seno;
        si := resize(pii, W+A+1) + pqs;
        sq := resize(pqc, W+A+1) - pis;
        yi <= si(W+A-1 downto A-1);
        yq <= sq(W+A-1 downto A-1);
        -- detector de fase
        ds := resize(yq, W+2);
        if yi < 0 then ds := -ds; end if;
        dq := resize(yi, W+2);
        if yq < 0 then dq := -dq; end if;
        if qpsk = '1' then e <= ds - dq; else e <= ds; end if;
        -- filtro PI
        integ <= integ + shift_left(resize(e, N), GI);
        fcw_r <= std_logic_vector(signed(fcw0)
                 + shift_left(resize(e, N), GP) + integ);
      end if;
    end if;
  end process;
  sal_i <= yi;
  sal_q <= yq;
  err   <= e;
  frec  <= integ;
end architecture;
