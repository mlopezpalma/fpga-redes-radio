-- 41a-estereo-sad: la misma entidad que estereo_sad.v (puertos, latencia
-- 6 + log2(D) y desempate por el menor d), con arrays en vez de vectores.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity estereo_sad is
  generic (ANCHO : integer := 160; BPP : integer := 8; D : integer := 16;
           DW : integer := 4; S : integer := 12);
  port (
    clk, rst, val_e, sof_e   : in  std_logic;
    izq_e, der_e             : in  std_logic_vector(BPP-1 downto 0);
    val_s, sof_s, dentro_s   : out std_logic;
    disp_s                   : out std_logic_vector(DW-1 downto 0);
    sad_s                    : out std_logic_vector(S-1 downto 0));
end entity;

architecture rtl of estereo_sad is
  constant P : integer := 2 * BPP;
  subtype pix is unsigned(BPP-1 downto 0);
  type columna is array (0 to 2) of pix;            -- filas y-2, y-1, y
  type columnas is array (0 to D-1) of columna;
  type sumas is array (0 to D-1) of unsigned(S-1 downto 0);
  type indices is array (0 to D-1) of unsigned(DW-1 downto 0);
  type nodos_s is array (1 to 2*D-1) of unsigned(S-1 downto 0);
  type nodos_d is array (1 to 2*D-1) of unsigned(DW-1 downto 0);
  signal pix_e : std_logic_vector(P-1 downto 0);
  signal w : std_logic_vector(9*P-1 downto 0);
  signal vv, sv, dv : std_logic;
  signal hist, ad : columnas := (others => (others => (others => '0')));
  signal c, c1, c2 : sumas := (others => (others => '0'));
  signal ts : nodos_s := (others => (others => '0'));
  signal td : nodos_d := (others => (others => '0'));
  signal run : unsigned(DW-1 downto 0) := (others => '0');
  signal v1, s1, k1, v2, s2, k2, v3, s3, k3 : std_logic := '0';
  signal fv, fs, fk : std_logic_vector(DW-1 downto 0) := (others => '0');
  -- columna más nueva (c = 2) de la ventana doble: mitad baja izq, alta der
  function col(w : std_logic_vector; h : integer) return columna is
    variable r : columna;
  begin
    for f in 0 to 2 loop
      r(f) := unsigned(w((3*f+2)*P + h*BPP + BPP-1 downto (3*f+2)*P + h*BPP));
    end loop;
    return r;
  end function;
begin
  pix_e <= der_e & izq_e;
  u_ventana : entity work.ventana3x3
    generic map (ANCHO => ANCHO, BPP => P)
    port map (clk => clk, rst => rst, val_e => val_e, sof_e => sof_e,
              pix_e => pix_e, val_s => vv, sof_s => sv, dentro => dv,
              ventana => w);

  calculo : process (clk)
    variable rd : columnas;
    variable l : columna;
  begin
    if rising_edge(clk) then
      -- etapa 1: historia de columnas derechas y diferencias absolutas
      if vv = '1' then
        l := col(w, 0);
        rd(0) := col(w, 1);
        for i in 1 to D-1 loop
          rd(i) := hist(i-1);
        end loop;
        hist <= rd;
        for i in 0 to D-1 loop
          for f in 0 to 2 loop
            if l(f) > rd(i)(f) then ad(i)(f) <= l(f) - rd(i)(f);
            else ad(i)(f) <= rd(i)(f) - l(f); end if;
          end loop;
        end loop;
        k1 <= dv and (run ?= D - 1);
        if dv = '0' then run <= (others => '0');
        elsif run /= D - 1 then run <= run + 1; end if;
        s1 <= sv;
      end if;
      v1 <= vv and not rst;
      if rst = '1' then run <= (others => '0'); end if;
      -- etapa 2: suma de cada columna
      if v1 = '1' then
        for i in 0 to D-1 loop
          c(i) <= resize(ad(i)(0), S) + ad(i)(1) + ad(i)(2);
        end loop;
        s2 <= s1; k2 <= k1;
      end if;
      v2 <= v1 and not rst;
      -- etapa 3: SAD de las columnas x, x-1 y x-2: las hojas del árbol
      if v2 = '1' then
        for i in 0 to D-1 loop
          ts(D+i) <= c(i) + c1(i) + c2(i);
          td(D+i) <= to_unsigned(i, DW);
        end loop;
        c1 <= c; c2 <= c1;
        s3 <= s2; k3 <= k2;
      end if;
      v3 <= v2 and not rst;
      -- árbol del mínimo: en empate gana el hijo 2j (menor d)
      for j in 1 to D-1 loop
        if ts(2*j+1) < ts(2*j) then
          ts(j) <= ts(2*j+1); td(j) <= td(2*j+1);
        else
          ts(j) <= ts(2*j); td(j) <= td(2*j);
        end if;
      end loop;
      fv <= fv(DW-2 downto 0) & (v3 and not rst);
      fs <= fs(DW-2 downto 0) & s3;
      fk <= fk(DW-2 downto 0) & k3;
      if rst = '1' then fv <= (others => '0'); end if;
      -- salida: la raíz, a cero fuera de la imagen
      val_s <= fv(DW-1) and not rst;
      sof_s <= fs(DW-1);
      dentro_s <= fk(DW-1);
      if fk(DW-1) = '1' then
        disp_s <= std_logic_vector(td(1)); sad_s <= std_logic_vector(ts(1));
      else
        disp_s <= (others => '0'); sad_s <= (others => '0');
      end if;
    end if;
  end process;
end architecture;
