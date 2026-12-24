-- Red densa 784-32-10 para MNIST (53a) en VHDL-2008: la misma entidad y el
-- mismo comportamiento ciclo a ciclo que rtl/mlp.v. Los pesos llegan como
-- constantes del paquete red_pkg (lo escribe entrena.py con rtl/*.hex).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.red_pkg.all;

entity mlp is
  generic (
    N0 : positive := 784;  N1 : positive := 32;  N2 : positive := 10;
    P  : positive := 8;    -- MAC por ciclo
    WA : positive := 32);  -- bits del acumulador y sesgos
  port (
    clk      : in  std_logic;
    rst      : in  std_logic;
    ent_val  : in  std_logic;                      -- palabra de 8 píxeles
    ent_dato : in  std_logic_vector(63 downto 0);  -- píxel 8m+k en el byte k
    listo    : out std_logic;                      -- espera una imagen
    val_sal  : out std_logic;                      -- un ciclo: clase lista
    clase    : out unsigned(3 downto 0);
    punt     : out signed(WA-1 downto 0));         -- logit de la clase
end entity;

architecture rtl of mlp is
  constant PAS1 : positive := (N1 + P - 1) / P;
  constant PAS2 : positive := (N2 + P - 1) / P;
  constant NPAL : positive := N0 / 8;
  type estado is (CARGA, CAPA1, DRENA1, CAPA2, DRENA2, ARGMAX);
  type t_img  is array (0 to NPAL-1) of std_logic_vector(63 downto 0);
  type t_byte is array (natural range <>) of unsigned(7 downto 0);
  type t_ent  is array (natural range <>) of signed(WA-1 downto 0);
  type t_prod is array (0 to P-1) of signed(16 downto 0);
  signal est      : estado := CARGA;
  signal img      : t_img;
  signal h        : t_byte(0 to PAS1*P-1);
  signal z        : t_ent(0 to PAS2*P-1);
  signal acc      : t_ent(0 to P-1);
  signal prod     : t_prod;
  signal i        : natural range 0 to 1023 := 0;
  signal q        : natural range 0 to 15 := 0;
  signal dir      : natural range 0 to 16383 := 0;
  signal nw       : natural range 0 to 127 := 0;
  signal k        : natural range 0 to 15 := 0;
  signal w1d, w2d : std_logic_vector(8*P-1 downto 0);
  signal imgd     : std_logic_vector(63 downto 0);
  signal hd       : unsigned(7 downto 0);
  signal v1, pr1, ul1, ca1, uq1, v2, pr2, ul2, ca2, uq2 : std_logic := '0';
  signal va, pra, ula, caa, uqa : std_logic := '0';
  signal fin, caf, uqf : std_logic := '0';
  signal sel1     : natural range 0 to 7 := 0;
  signal q1, qa, q2, qf : natural range 0 to 15 := 0;
  signal xo       : unsigned(7 downto 0);
  signal wo       : std_logic_vector(8*P-1 downto 0);
  signal mejor    : signed(WA-1 downto 0);
  signal cl       : natural range 0 to 15 := 0;

  -- ReLU, desplazamiento aritmético de S1 bits y saturación a 8 bits
  function satura(a : signed) return unsigned is
    constant s : signed(a'length-1 downto 0) := shift_right(a, S1);
  begin
    if s < 0 then
      return to_unsigned(0, 8);
    elsif s > 255 then
      return to_unsigned(255, 8);
    end if;
    return unsigned(s(7 downto 0));
  end function;
begin
  listo <= '1' when est = CARGA else '0';

  process (clk)
    variable capa  : boolean;
    variable nmax  : natural;
    variable qmax  : natural;
    variable base  : signed(WA-1 downto 0);
    variable mayor : boolean;
  begin
    if rising_edge(clk) then
      capa := est = CAPA2;
      if capa then
        nmax := N1 - 1;  qmax := PAS2 - 1;
      else
        nmax := N0 - 1;  qmax := PAS1 - 1;
      end if;
      -- etapa 0: control y direcciones
      if rst = '1' then
        est <= CARGA;  nw <= 0;
      else
        case est is
          when CARGA =>
            if ent_val = '1' then
              nw <= nw + 1;
              if nw = NPAL - 1 then
                nw <= 0;  i <= 0;  q <= 0;  dir <= 0;  est <= CAPA1;
              end if;
            end if;
          when CAPA1 | CAPA2 =>             -- un término de P neuronas por ciclo
            dir <= dir + 1;
            if i = nmax then
              i <= 0;
              if q = qmax then
                est <= DRENA2 when capa else DRENA1;
              else
                q <= q + 1;
              end if;
            else
              i <= i + 1;
            end if;
          when DRENA1 =>
            if fin = '1' and uqf = '1' then
              i <= 0;  q <= 0;  dir <= 0;  est <= CAPA2;
            end if;
          when DRENA2 =>
            if fin = '1' and uqf = '1' then
              k <= 0;  est <= ARGMAX;
            end if;
          when ARGMAX =>
            k <= k + 1;
            if k = N2 - 1 then
              est <= CARGA;
            end if;
        end case;
      end if;

      -- etapa 1: lectura de las memorias (fuera de rango, el dato no se usa)
      if est = CARGA and ent_val = '1' then
        img(nw) <= ent_dato;
      end if;
      imgd <= img(i / 8);
      if dir < W1'length then w1d <= W1(dir); end if;
      if dir < W2'length then w2d <= W2(dir); end if;
      if i < h'length then hd <= h(i); end if;
      v1   <= '1' when (est = CAPA1 or est = CAPA2) and rst = '0' else '0';
      pr1  <= '1' when i = 0 else '0';
      ul1  <= '1' when i = nmax else '0';
      ca1  <= '1' when capa else '0';
      uq1  <= '1' when q = qmax else '0';
      q1   <= q;
      sel1 <= i mod 8;

      -- etapa 2: operandos registrados (corta el camino BRAM-multiplicador)
      if ca1 = '1' then
        xo <= hd;  wo <= w2d;
      else
        xo <= unsigned(imgd(8*sel1+7 downto 8*sel1));  wo <= w1d;
      end if;
      va <= v1 and not rst;  pra <= pr1;  ula <= ul1;  caa <= ca1;  uqa <= uq1;
      qa <= q1;

      -- etapa 3: P productos de 9 x 8 bits con signo
      for m in 0 to P-1 loop
        prod(m) <= signed('0' & xo) * signed(wo(8*m+7 downto 8*m));
      end loop;
      v2 <= va and not rst;  pr2 <= pra;  ul2 <= ula;  ca2 <= caa;  uq2 <= uqa;
      q2 <= qa;

      -- etapa 4: P acumuladores; el primer término carga el sesgo
      if v2 = '1' then
        for m in 0 to P-1 loop
          if pr2 = '0' then
            base := acc(m);
          elsif ca2 = '1' then
            base := signed(B2(q2*P + m));
          else
            base := signed(B1(q2*P + m));
          end if;
          acc(m) <= base + resize(prod(m), WA);
        end loop;
      end if;
      fin <= v2 and ul2 and not rst;  caf <= ca2;  uqf <= uq2;  qf <= q2;

      -- etapa 5: ReLU, desplazamiento y saturación (capa 1) o logits
      if fin = '1' then
        for m in 0 to P-1 loop
          if caf = '1' then
            z(qf*P + m) <= acc(m);
          else
            h(qf*P + m) <= satura(acc(m));
          end if;
        end loop;
      end if;

      -- argmax: gana el primer índice con el logit mayor
      val_sal <= '0';
      if est = ARGMAX and rst = '0' then
        mayor := k = 0 or z(k) > mejor;
        if mayor then
          mejor <= z(k);  cl <= k;
        end if;
        if k = N2 - 1 then
          clase   <= to_unsigned(k, 4) when mayor else to_unsigned(cl, 4);
          punt    <= z(k) when mayor else mejor;
          val_sal <= '1';
        end if;
      end if;
    end if;
  end process;
end architecture;
