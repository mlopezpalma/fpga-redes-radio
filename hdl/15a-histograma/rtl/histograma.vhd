-- Histograma en VHDL-2008: la misma entidad y el mismo comportamiento
-- ciclo a ciclo que rtl/histograma.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity histograma is
  generic (
    B : positive := 10;    -- bits de la muestra
    W : positive := 18);   -- bits de cada cuenta
  port (
    clk        : in  std_logic;
    rst        : in  std_logic;
    val        : in  std_logic;
    dato       : in  std_logic_vector(B-1 downto 0);
    lee        : in  std_logic;
    dir        : in  std_logic_vector(B-1 downto 0);
    cuenta     : out std_logic_vector(W-1 downto 0);
    val_cuenta : out std_logic;
    listo      : out std_logic);
end entity;

architecture rtl of histograma is
  type mem_t is array (0 to 2**B - 1) of unsigned(W-1 downto 0);
  signal mem : mem_t;
  constant MAX : unsigned(W-1 downto 0) := (others => '1');
  signal borrando, v1, r1, vw, listo_r : std_logic := '0';
  signal ptr, a1, aw : unsigned(B-1 downto 0);
  signal q, nw : unsigned(W-1 downto 0);
  signal viejo, nuevo, wd : unsigned(W-1 downto 0);
  signal we, fwd : std_logic;
  signal wa, ra : unsigned(B-1 downto 0);
begin
  -- etapa 1: anticipación, suma con saturación y puertos de la BRAM
  fwd <= '1' when vw = '1' and aw = a1 else '0';
  viejo <= nw when fwd = '1' else q;
  nuevo <= MAX when viejo = MAX else viejo + 1;
  we <= borrando or v1;
  wa <= ptr when borrando = '1' else a1;
  wd <= (others => '0') when borrando = '1' else nuevo;
  ra <= unsigned(dato) when val = '1' else unsigned(dir);
  listo <= listo_r;

  memoria : process (clk)
  begin
    if rising_edge(clk) then
      q <= mem(to_integer(ra));
      if we = '1' then
        mem(to_integer(wa)) <= wd;
      end if;
    end if;
  end process;

  control : process (clk)
  begin
    if rising_edge(clk) then
      a1 <= ra;
      v1 <= val and listo_r;
      r1 <= lee and not val and listo_r;
      aw <= wa;
      nw <= wd;
      vw <= we;
      cuenta <= std_logic_vector(viejo);
      val_cuenta <= r1;
      if rst = '1' then
        borrando <= '1';
        ptr <= (others => '0');
        listo_r <= '0';
        v1 <= '0'; r1 <= '0'; vw <= '0'; val_cuenta <= '0';
      elsif borrando = '1' then
        ptr <= ptr + 1;
        if ptr = 2**B - 1 then
          borrando <= '0';
          listo_r <= '1';
        end if;
      end if;
    end if;
  end process;
end architecture;
