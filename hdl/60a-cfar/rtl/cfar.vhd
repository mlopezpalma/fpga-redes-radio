-- Detector de ocupación (60a) en VHDL-2008: el mismo diseño que rtl/cfar.v.
-- CA-CFAR por bin (2^FT·Y > TQ·Z; Z, suma de 2H referencias) y máscara.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity cfar is
  generic (
    N : positive := 128;  WP : positive := 35;     -- bins y bits
    H : positive := 4;    G  : natural  := 2;      -- referencias y guardas
    FT : natural := 8;    WT : positive := 12;  TQ : natural := 87;   -- t = TQ / 2^FT
    KMIN : natural := 1;  KMAX : natural := 63;    -- bins que se deciden
    CB : positive := 4;   C : positive := 15);     -- bins por canal y canales
  port (
    clk, rst : in  std_logic;
    ent_val  : in  std_logic;
    ent_k    : in  std_logic_vector(integer(ceil(log2(real(N)))) - 1 downto 0);
    ent_pot  : in  std_logic_vector(WP-1 downto 0);
    det_val  : out std_logic;
    det_k    : out std_logic_vector(integer(ceil(log2(real(N)))) - 1 downto 0);
    det      : out std_logic;
    ocu_val  : out std_logic;
    ocu_mask : out std_logic_vector(C-1 downto 0);
    ocupado  : out std_logic);
end entity;

architecture rtl of cfar is
  constant B  : natural := integer(ceil(log2(real(N))));
  constant WZ : natural := WP + integer(ceil(log2(real(2 * H))));
  type mem_t is array (0 to N-1) of std_logic_vector(WP-1 downto 0);
  signal mem : mem_t;
  signal k, dir, k0, k1, k2, k3 : unsigned(B-1 downto 0) := (others => '0');
  signal s                          : natural range 0 to 2 * H := 0;
  signal ocu                        : std_logic := '0';
  signal v0, pri0, ult0, v1, pri1, ult1, fin2, fin3, cierra : std_logic := '0';
  signal q, y                       : unsigned(WP-1 downto 0) := (others => '0');
  signal z                          : unsigned(WZ-1 downto 0) := (others => '0');
  signal lado_y                     : unsigned(WP+FT-1 downto 0) := (others => '0');
  signal lado_z                     : unsigned(WZ+WT-1 downto 0) := (others => '0');
  signal dets                       : std_logic_vector(N/2-1 downto 0) := (others => '0');
begin
  ocupado <= ocu;

  process (clk)
    variable mayor : std_logic;
  begin
    if rising_edge(clk) then
      -- memoria del espectro
      if ent_val = '1' then mem(to_integer(unsigned(ent_k))) <= ent_pot; end if;

      -- etapa 0: bin k y lectura s (0: la celda; 1..H: izquierda; H+1..2H: derecha)
      v0 <= '0';
      if rst = '1' then
        ocu <= '0';
      elsif ocu = '0' then
        if ent_val = '1' and unsigned(ent_k) = N - 1 then
          ocu <= '1';  k <= to_unsigned(KMIN, B);  s <= 0;
        end if;
      else
        v0 <= '1';
        if s = 0 then    dir <= k;
        elsif s <= H then dir <= k - to_unsigned(G + s, B);          -- módulo N
        else             dir <= k + to_unsigned(G + s - H, B);
        end if;
        pri0 <= '1' when s = 0 else '0';
        ult0 <= '1' when s = 2 * H else '0';
        k0   <= k;
        if s = 2 * H then
          s <= 0;
          if k = KMAX then ocu <= '0'; else k <= k + 1; end if;
        else
          s <= s + 1;
        end if;
      end if;

      -- etapa 1: lectura
      q  <= unsigned(mem(to_integer(dir)));
      v1 <= v0 and not rst;  pri1 <= pri0;  ult1 <= ult0;  k1 <= k0;

      -- etapa 2: Y y la suma Z
      if v1 = '1' then
        if pri1 = '1' then y <= q;  z <= (others => '0');
        else               z <= z + q;
        end if;
      end if;
      fin2 <= v1 and ult1 and not rst;
      k2   <= k1;

      -- etapa 3: los dos lados de la comparación
      lado_y <= shift_left(resize(y, WP + FT), FT);
      lado_z <= z * to_unsigned(TQ, WT);
      fin3   <= fin2 and not rst;
      k3     <= k2;

      -- etapa 4: decisión y máscara
      mayor := '1' when lado_y > lado_z else '0';
      det_val <= fin3 and not rst;
      det_k   <= std_logic_vector(k3);
      det     <= mayor;
      if rst = '1' then dets <= (others => '0');
      elsif fin3 = '1' then dets(to_integer(k3)) <= mayor;
      end if;
      cierra  <= fin3 and (k3 ?= KMAX) and not rst;
      ocu_val <= cierra;
      if cierra = '1' then
        for ch in 1 to C loop
          ocu_mask(ch-1) <= dets(CB*ch-1) or dets(CB*ch) or dets(CB*ch+1);
        end loop;
      end if;
    end if;
  end process;
end architecture;
