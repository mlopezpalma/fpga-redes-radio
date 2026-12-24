-- Red binaria de 56a en VHDL-2008: la misma entidad y los mismos ciclos que
-- rtl/bnn.v. Pesos y umbrales en red_pkg (lo escribe entrena.py).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.red_pkg.all;

entity bnn is
  generic (
    N0 : positive := 784;  N1 : positive := 128;  N2 : positive := 10;
    S  : positive := 16;   -- bits por neurona y ciclo
    P  : positive := 8;    -- neuronas en paralelo
    BT : positive := 10);  -- bits de contadores y umbrales
  port (
    clk      : in  std_logic;
    rst      : in  std_logic;
    ent_val  : in  std_logic;
    ent_dato : in  std_logic_vector(63 downto 0);
    listo    : out std_logic := '1';
    val_sal  : out std_logic := '0';
    clase    : out std_logic_vector(3 downto 0) := (others => '0');
    punt     : out std_logic_vector(BT-1 downto 0) := (others => '0'));
end entity;

architecture rtl of bnn is
  constant NQ1 : natural := (N1 + P - 1) / P;
  constant NQ2 : natural := (N2 + P - 1) / P;
  constant NC1 : natural := N0 / S;
  constant NC2 : natural := N1 / S;
  constant NPAL : natural := N0 / 8;
  constant PPT : natural := S / 8;
  type estado_t is (CARGA, CAPA1, DRENA1, CAPA2, DRENA2, ARGMAX, FIN);
  type img_t is array (0 to NC1 - 1) of std_logic_vector(S-1 downto 0);
  type z_t is array (0 to NQ2 * P - 1) of unsigned(BT-1 downto 0);

  -- popcount recursivo: el árbol de sumadores de rtl/popcount.v
  function cuenta(v : std_logic_vector) return natural is
    constant n : natural := v'length;
    alias a : std_logic_vector(n-1 downto 0) is v;
  begin
    if n = 1 then
      if a(0) = '1' then return 1; else return 0; end if;
    end if;
    return cuenta(a(n-1 downto n/2)) + cuenta(a(n/2-1 downto 0));
  end function;

  signal est    : estado_t := CARGA;
  signal img    : img_t;
  signal hid    : std_logic_vector(N1-1 downto 0) := (others => '0');
  signal z      : z_t := (others => (others => '0'));
  signal dir    : natural range 0 to 1023 := 0;
  signal c, q   : natural range 0 to 63 := 0;
  signal nw     : natural range 0 to 127 := 0;
  signal trozo  : std_logic_vector(S-1 downto 0) := (others => '0');
  signal k      : natural range 0 to 15 := 0;
  signal espera : natural range 0 to 3 := 0;
  signal mejor  : unsigned(BT-1 downto 0) := (others => '0');
  signal wq     : std_logic_vector(P*S-1 downto 0) := (others => '0');
  signal tq, t2 : std_logic_vector(P*BT-1 downto 0) := (others => '0');
  signal xi, xh : std_logic_vector(S-1 downto 0) := (others => '0');
  signal v_e1, pri_e1, ult_e1, capa_e1, v_e2, capa_e2 : std_logic := '0';
  signal q_e1, q_e2 : natural range 0 to 63 := 0;
  signal acc    : std_logic_vector(P*BT-1 downto 0) := (others => '0');
begin
  process (clk)
    variable bits8 : std_logic_vector(7 downto 0);
    variable tn    : std_logic_vector(S-1 downto 0);
    variable capa  : boolean;
    variable cmax, qmax : natural;
    variable x     : std_logic_vector(S-1 downto 0);
    variable a     : unsigned(BT-1 downto 0);
  begin
    if rising_edge(clk) then
      capa := est = CAPA2;
      if capa then                     -- (GHDL 1.0 --synth falla con
        cmax := NC2 - 1;  qmax := NQ2 - 1;  -- «:= ... when ... else»)
      else
        cmax := NC1 - 1;  qmax := NQ1 - 1;
      end if;
      -- etapa 0: control y carga de la imagen (bit 7 de cada píxel)
      val_sal <= '0';
      if rst = '1' then
        est <= CARGA;  listo <= '1';  nw <= 0;
      else
        case est is
          when CARGA =>
            if ent_val = '1' then
              for b in 0 to 7 loop
                bits8(b) := ent_dato(8*b + 7);
              end loop;
              tn := bits8 & trozo(S-1 downto 8);
              trozo <= tn;
              if nw mod PPT = PPT - 1 then img(nw / PPT) <= tn; end if;
              nw <= nw + 1;
              if nw = NPAL - 1 then
                est <= CAPA1;  listo <= '0';  nw <= 0;
                dir <= 0;  c <= 0;  q <= 0;
              end if;
            end if;
          when CAPA1 | CAPA2 =>
            dir <= dir + 1;
            c <= 0 when c = cmax else c + 1;
            if c = cmax then q <= q + 1; end if;
            if c = cmax and q = qmax then
              est <= DRENA2 when capa else DRENA1;
              espera <= 0;  q <= 0;
            end if;
          when DRENA1 | DRENA2 =>
            espera <= espera + 1;
            if espera = 2 then
              est <= CAPA2 when est = DRENA1 else ARGMAX;  k <= 0;
            end if;
          when ARGMAX =>
            if k = 0 or z(k) > mejor then
              mejor <= z(k);  clase <= std_logic_vector(to_unsigned(k, 4));
            end if;
            k <= k + 1;
            if k = N2 - 1 then est <= FIN; end if;
          when FIN =>
            val_sal <= '1';  punt <= std_logic_vector(mejor);
            listo <= '1';  est <= CARGA;
        end case;
      end if;
      -- etapa 1: lecturas síncronas
      if dir < W'length then wq <= W(dir); end if;
      if q < NQ1 then tq <= T(q); end if;
      if c < NC1 then xi <= img(c); end if;
      xh <= hid(S*(c mod NC2) + S - 1 downto S*(c mod NC2));
      v_e1 <= '1' when est = CAPA1 or est = CAPA2 else '0';
      pri_e1 <= '1' when c = 0 else '0';
      ult_e1 <= '1' when c = cmax else '0';
      capa_e1 <= '1' when capa else '0';
      q_e1 <= q;
      -- etapa 2: XNOR, popcount y acumulación en P carriles
      x := xh when capa_e1 = '1' else xi;
      if v_e1 = '1' then
        for m in 0 to P - 1 loop
          a := (others => '0') when pri_e1 = '1'
               else unsigned(acc(BT*m + BT - 1 downto BT*m));
          a := a + cuenta(wq(S*m + S - 1 downto S*m) xnor x);
          acc(BT*m + BT - 1 downto BT*m) <= std_logic_vector(a);
        end loop;
      end if;
      v_e2 <= v_e1 and ult_e1;  capa_e2 <= capa_e1;  q_e2 <= q_e1;  t2 <= tq;
      -- etapa 3: umbral (capa 1) o puntuación (capa 2)
      if v_e2 = '1' then
        for m in 0 to P - 1 loop
          a := unsigned(acc(BT*m + BT - 1 downto BT*m));
          if capa_e2 = '0' then
            hid(P*q_e2 + m) <= '1' when a >= unsigned(t2(BT*m + BT - 1 downto BT*m))
                             else '0';
          else
            z(P*q_e2 + m) <= a;
          end if;
        end loop;
      end if;
    end if;
  end process;
end architecture;
