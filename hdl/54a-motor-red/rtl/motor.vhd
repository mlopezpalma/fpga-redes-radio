-- Motor de red densa programable (54a): la misma entidad y el mismo
-- comportamiento ciclo a ciclo que motor.v. Las memorias empiezan a cero.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity motor is
  generic (
    P  : natural := 8;  LP : natural := 3;  WA : natural := 32;
    AA : natural := 8;  AB : natural := 6;  AD : natural := 3;
    AF : natural := 6;  T  : natural := 16; AM : natural := 20;
    NZ : natural := 16);
  port (
    clk, rst   : in  std_logic;
    cfg_we     : in  std_logic;
    cfg_dir    : in  std_logic_vector(11 downto 0);
    cfg_dato   : in  std_logic_vector(31 downto 0);
    ent_val    : in  std_logic;
    ent_dato   : in  std_logic_vector(8*P-1 downto 0);
    listo      : out std_logic;
    val_sal    : out std_logic;
    clase      : out std_logic_vector(3 downto 0);
    punt       : out std_logic_vector(WA-1 downto 0);
    mem_pide   : out std_logic;
    mem_dir    : out std_logic_vector(AM-1 downto 0);
    mem_lon    : out std_logic_vector(7 downto 0);
    mem_acepta : in  std_logic;
    mem_val    : in  std_logic;
    mem_dato   : in  std_logic_vector(8*P-1 downto 0));
end entity;

architecture rtl of motor is
  constant DESC : unsigned(2 downto 0) := "000";
  constant IMAGEN : unsigned(2 downto 0) := "001";
  constant CALC : unsigned(2 downto 0) := "010";
  constant DRENA : unsigned(2 downto 0) := "011";
  constant ARGMAX : unsigned(2 downto 0) := "100";
  constant F_PARA : unsigned(1 downto 0) := "00";
  constant F_DESC : unsigned(1 downto 0) := "01";
  constant F_PIDE : unsigned(1 downto 0) := "10";
  subtype palabra is std_logic_vector(8*P-1 downto 0);
  type t_d is array (0 to 4*2**AD-1) of std_logic_vector(31 downto 0);
  type t_w is array (natural range <>) of palabra;
  type t_b is array (0 to 2**AB-1) of std_logic_vector(WA-1 downto 0);
  type t_bm is array (0 to P-1) of t_b;
  type t_acc is array (0 to P-1) of signed(WA-1 downto 0);
  type t_prod is array (0 to P-1) of signed(16 downto 0);
  type t_z is array (0 to NZ-1) of signed(WA-1 downto 0);
  signal dmem : t_d := (others => (others => '0'));
  signal est : unsigned(2 downto 0) := DESC;
  signal c : unsigned(1 downto 0) := "00";
  signal d : unsigned(AD-1 downto 0) := (others => '0');
  signal dq, fq : std_logic_vector(31 downto 0) := (others => '0');
  signal N, M : unsigned(15 downto 0) := (others => '0');
  signal xb, yb : unsigned(AA-1 downto 0) := (others => '0');
  signal bb : unsigned(AB-1 downto 0) := (others => '0');
  signal S : unsigned(4 downto 0) := (others => '0');
  signal ult : std_logic := '0';
  signal i : unsigned(15 downto 0) := (others => '0');
  signal q : unsigned(11 downto 0) := (others => '0');
  signal nw : unsigned(AA-1 downto 0) := (others => '0');
  signal k : unsigned(4 downto 0) := (others => '0');
  signal fin, uqf : std_logic := '0';
  signal qf : unsigned(11 downto 0) := (others => '0');
  signal pas : unsigned(11 downto 0);
  signal npal : unsigned(15 downto 0);
  signal hay, emite, espera, arranca, acepta : std_logic;
  -- buscador
  signal fe : unsigned(1 downto 0) := F_PARA;
  signal fc : unsigned(1 downto 0) := "00";
  signal fd : unsigned(AD-1 downto 0) := (others => '0');
  signal fdir, resto, lon : unsigned(AM-1 downto 0) := (others => '0');
  signal fult : std_logic := '0';
  signal pide : std_logic := '0';
  signal mdir : unsigned(AM-1 downto 0) := (others => '0');
  signal mlon : unsigned(7 downto 0) := (others => '0');
  signal reservado : unsigned(AF downto 0) := (others => '0');
  -- FIFO y activaciones
  signal fifo : t_w(0 to 2**AF-1) := (others => (others => '0'));
  signal wp, rp : unsigned(AF downto 0) := (others => '0');
  signal wd, xd, ysal : palabra := (others => '0');
  signal act : t_w(0 to 2**AA-1) := (others => (others => '0'));
  -- pipeline
  signal v1, pr1, ul1, uq1, va, pra, ula, uqa, v2, pr2, ul2, uq2 : std_logic := '0';
  signal q1, qa, q2 : unsigned(11 downto 0) := (others => '0');
  signal sel1 : unsigned(LP-1 downto 0) := (others => '0');
  signal xo : std_logic_vector(7 downto 0) := (others => '0');
  signal wo : palabra := (others => '0');
  signal prod : t_prod := (others => (others => '0'));
  signal bmem : t_bm := (others => (others => (others => '0')));
  signal bq : t_acc := (others => (others => '0'));
  signal acc : t_acc := (others => (others => '0'));
  signal z : t_z := (others => (others => '0'));
  signal mejor : signed(WA-1 downto 0) := (others => '0');
  signal cl : unsigned(3 downto 0) := (others => '0');
  signal zk : signed(WA-1 downto 0);
  signal mayor : std_logic;

  function satura(a : signed; sh : unsigned) return std_logic_vector is
    variable v : signed(a'length-1 downto 0);
  begin
    v := shift_right(a, to_integer(sh));
    if v < 0 then return x"00";
    elsif v > 255 then return x"ff";
    else return std_logic_vector(v(7 downto 0));
    end if;
  end function;
begin
  -- ---- tabla de descriptores
  process (clk) begin
    if rising_edge(clk) then
      if cfg_we = '1' and cfg_dir(11) = '0' then
        dmem(to_integer(unsigned(cfg_dir(AD+1 downto 0)))) <= cfg_dato;
      end if;
      dq <= dmem(to_integer(d & c));
      if fc = 1 then                    -- palabras 0, 3 y 2 del buscador
        fq <= dmem(to_integer(fd & "11"));
      else
        fq <= dmem(to_integer(fd & fc));
      end if;
    end if;
  end process;

  pas <= resize(shift_right(resize(M, 17) + P - 1, LP), 12);
  npal <= resize(shift_right(resize(N, 17) + P - 1, LP), 16);
  hay <= '1' when wp /= rp else '0';
  emite <= '1' when est = CALC and hay = '1' else '0';
  espera <= '1' when est = CALC and hay = '0' else '0';
  listo <= '1' when est = IMAGEN else '0';
  arranca <= '1' when est = IMAGEN and ent_val = '1' and nw = 0 and rst = '0'
             else '0';

  -- ---- control
  process (clk) begin
    if rising_edge(clk) then
      if rst = '1' then
        est <= DESC;  d <= (others => '0');  c <= "00";
      elsif cfg_we = '1' and (est = IMAGEN or est = DESC) then
        est <= DESC;  d <= (others => '0');  c <= "00";
      else
        case est is
          when DESC =>
            c <= c + 1;
            if c = 2 then
              N <= unsigned(dq(15 downto 0));  M <= unsigned(dq(31 downto 16));
            end if;
            if c = 3 then
              xb <= unsigned(dq(AA-1 downto 0));
              yb <= unsigned(dq(8+AA-1 downto 8));
              bb <= unsigned(dq(16+AB-1 downto 16));
              S <= unsigned(dq(28 downto 24));  ult <= dq(31);
              i <= (others => '0');  q <= (others => '0');
              nw <= (others => '0');  c <= "00";
              if d = 0 then est <= IMAGEN; else est <= CALC; end if;
            end if;
          when IMAGEN =>
            if ent_val = '1' then
              nw <= nw + 1;
              if resize(nw, 16) = npal - 1 then est <= CALC; end if;
            end if;
          when CALC =>
            if hay = '1' then
              if i = N - 1 then
                i <= (others => '0');
                if q = pas - 1 then est <= DRENA; else q <= q + 1; end if;
              else
                i <= i + 1;
              end if;
            end if;
          when DRENA =>
            if fin = '1' and uqf = '1' then
              if ult = '1' then
                k <= (others => '0');  est <= ARGMAX;
              else
                d <= d + 1;  est <= DESC;
              end if;
            end if;
          when others =>
            k <= k + 1;
            if resize(k, 16) = M - 1 then
              d <= (others => '0');  est <= DESC;
            end if;
        end case;
      end if;
    end if;
  end process;

  -- ---- buscador de pesos
  lon <= resto when resto < T else to_unsigned(T, AM);
  acepta <= pide and mem_acepta;
  mem_pide <= pide;
  mem_dir <= std_logic_vector(mdir);
  mem_lon <= std_logic_vector(mlon);
  process (clk) begin
    if rising_edge(clk) then
      if rst = '1' then
        fe <= F_PARA;  pide <= '0';
      else
        case fe is
          when F_PARA =>
            if arranca = '1' then
              fd <= (others => '0');  fc <= "00";  fe <= F_DESC;
            end if;
          when F_DESC =>
            fc <= fc + 1;
            if fc = 1 then fdir <= unsigned(fq(AM-1 downto 0)); end if;
            if fc = 2 then resto <= unsigned(fq(AM-1 downto 0)); end if;
            if fc = 3 then
              fult <= fq(31);
              fc <= "00";  fe <= F_PIDE;
            end if;
          when others =>
            if acepta = '1' then
              pide <= '0';
              fdir <= fdir + mlon;  resto <= resto - mlon;
            elsif pide = '0' then
              if resto = 0 then
                if fult = '1' then fe <= F_PARA;
                else fd <= fd + 1;  fe <= F_DESC;
                end if;
              elsif to_integer(reservado) + to_integer(lon) <= 2**AF then
                pide <= '1';  mdir <= fdir;  mlon <= lon(7 downto 0);
              end if;
            end if;
        end case;
      end if;
      if rst = '1' then
        reservado <= (others => '0');
      elsif acepta = '1' and emite = '1' then
        reservado <= reservado + resize(mlon, AF+1) - 1;
      elsif acepta = '1' then
        reservado <= reservado + resize(mlon, AF+1);
      elsif emite = '1' then
        reservado <= reservado - 1;
      end if;
    end if;
  end process;

  -- ---- FIFO de pesos
  process (clk) begin
    if rising_edge(clk) then
      if rst = '1' then wp <= (others => '0');
      elsif mem_val = '1' then wp <= wp + 1;
      end if;
      if mem_val = '1' then
        fifo(to_integer(wp(AF-1 downto 0))) <= mem_dato;
      end if;
      if rst = '1' then rp <= (others => '0');
      elsif emite = '1' then rp <= rp + 1;
      end if;
      if emite = '1' then wd <= fifo(to_integer(rp(AF-1 downto 0))); end if;
    end if;
  end process;

  -- ---- activaciones
  process (clk) begin
    if rising_edge(clk) then
      if est = IMAGEN and ent_val = '1' then
        act(to_integer(xb + nw)) <= ent_dato;
      elsif fin = '1' and ult = '0' then
        act(to_integer(yb + qf(AA-1 downto 0))) <= ysal;
      end if;
      xd <= act(to_integer(xb + i(AA+LP-1 downto LP)));
    end if;
  end process;

  -- ---- etapas 1 a 4
  process (clk)
    variable b : signed(WA-1 downto 0);
  begin
    if rising_edge(clk) then
      v1 <= emite and not rst;
      if i = 0 then pr1 <= '1'; else pr1 <= '0'; end if;
      if i = N - 1 then ul1 <= '1'; else ul1 <= '0'; end if;
      if q = pas - 1 then uq1 <= '1'; else uq1 <= '0'; end if;
      q1 <= q;  sel1 <= i(LP-1 downto 0);
      -- etapa 2
      xo <= xd(8*to_integer(sel1)+7 downto 8*to_integer(sel1));  wo <= wd;
      va <= v1 and not rst;  pra <= pr1;  ula <= ul1;  uqa <= uq1;  qa <= q1;
      -- etapa 3: productos y sesgos
      for j in 0 to P-1 loop
        prod(j) <= signed('0' & xo) * signed(wo(8*j+7 downto 8*j));
        if cfg_we = '1' and cfg_dir(11) = '1'
           and to_integer(unsigned(cfg_dir(LP-1 downto 0))) = j then
          bmem(j)(to_integer(unsigned(cfg_dir(AB+LP-1 downto LP)))) <= cfg_dato;
        end if;
        bq(j) <= signed(bmem(j)(to_integer(bb + qa(AB-1 downto 0))));
      end loop;
      v2 <= va and not rst;  pr2 <= pra;  ul2 <= ula;  uq2 <= uqa;  q2 <= qa;
      -- etapa 4: acumuladores
      if v2 = '1' then
        for j in 0 to P-1 loop
          if pr2 = '1' then b := bq(j); else b := acc(j); end if;
          acc(j) <= b + resize(prod(j), WA);
        end loop;
      end if;
      fin <= v2 and ul2 and not rst;  uqf <= uq2;  qf <= q2;
    end if;
  end process;

  -- ---- etapa 5: ReLU, desplazamiento y saturación, o logits
  gen_sal : for h in 0 to P-1 generate
    ysal(8*h+7 downto 8*h) <= satura(acc(h), S);
  end generate;
  process (clk) begin
    if rising_edge(clk) then
      if fin = '1' and ult = '1' then
        for j in 0 to P-1 loop
          if to_integer(qf) * P + j < NZ then
            z(to_integer(qf) * P + j) <= acc(j);
          end if;
        end loop;
      end if;
    end if;
  end process;

  -- ---- argmax
  zk <= z(to_integer(k(3 downto 0)));
  mayor <= '1' when k = 0 or zk > mejor else '0';
  process (clk) begin
    if rising_edge(clk) then
      val_sal <= '0';
      if est = ARGMAX and rst = '0' then
        if mayor = '1' then mejor <= zk;  cl <= k(3 downto 0); end if;
        if resize(k, 16) = M - 1 then
          if mayor = '1' then
            clase <= std_logic_vector(k(3 downto 0));
            punt <= std_logic_vector(zk);
          else
            clase <= std_logic_vector(cl);
            punt <= std_logic_vector(mejor);
          end if;
          val_sal <= '1';
        end if;
      end if;
    end if;
  end process;
end architecture;
