-- Capa convolucional 3x3 en flujo: la misma entidad que conv3x3.v (puertos,
-- plegado, latencia y tablas; ver el .v). Las tablas salen de pesos_pkg.vhd.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.pesos_pkg.all;

entity conv3x3 is
  generic (ANCHO : integer := 28; CI : integer := 1; CO : integer := 4;
           PI : integer := 1; PO : integer := 1; CAPA : integer := 1);
  port (
    clk, rst, val_e, sof_e : in  std_logic;
    pix_e                  : in  std_logic_vector(8*CI-1 downto 0);
    val_s, sof_s           : out std_logic;
    pix_s                  : out std_logic_vector(8*CO-1 downto 0));
end entity;

architecture rtl of conv3x3 is
  function log2c(n : integer) return integer is
    variable r : integer := 0;
  begin
    while 2**r < n loop r := r + 1; end loop;
    return r;
  end function;
  constant NI : integer := CI / PI;
  constant NO : integer := CO / PO;
  constant F  : integer := NI * NO;
  constant WA : integer := 17 + log2c(9 * CI);
  constant WS : integer := 16 + log2c(9 * PI);
  constant WP : integer := WA + 17;
  constant BPP : integer := 8 * CI;
  constant NM : integer := 9 * PI * PO;

  function elige(a, b : integer_vector) return integer_vector is
  begin
    if CAPA = 1 then return a; else return b; end if;
  end function;
  constant TW : integer_vector := elige(C1_W, C2_W);
  constant TB : integer_vector := elige(C1_B, C2_B);
  constant TM : integer_vector := elige(C1_M0, C2_M0);
  constant TD : integer_vector := elige(C1_DESP, C2_DESP);

  -- las mismas tablas que c<CAPA>_pesos.hex y c<CAPA>_req.hex
  type rom_w_t is array (0 to F-1) of std_logic_vector(8*NM-1 downto 0);
  type rom_r_t is array (0 to NO-1) of std_logic_vector(54*PO-1 downto 0);
  function hace_rom_w return rom_w_t is
    variable r : rom_w_t;
    variable o, i, n : integer;
  begin
    for k in 0 to F-1 loop
      for q in 0 to PO-1 loop
        for p in 0 to PI-1 loop
          for j in 0 to 8 loop
            o := (k / NI) * PO + q;
            i := (k mod NI) * PI + p;
            n := (q * PI + p) * 9 + j;
            r(k)(8*n+7 downto 8*n) :=
              std_logic_vector(to_signed(TW((o*CI + i)*9 + j), 8));
          end loop;
        end loop;
      end loop;
    end loop;
    return r;
  end function;
  function hace_rom_r return rom_r_t is
    variable r : rom_r_t;
    variable o : integer;
  begin
    for g in 0 to NO-1 loop
      for q in 0 to PO-1 loop
        o := g * PO + q;
        r(g)(54*q+31 downto 54*q)    := std_logic_vector(to_signed(TB(o), 32));
        r(g)(54*q+47 downto 54*q+32) := std_logic_vector(to_unsigned(TM(o), 16));
        r(g)(54*q+53 downto 54*q+48) := std_logic_vector(to_unsigned(TD(o), 6));
      end loop;
    end loop;
    return r;
  end function;
  constant ROM_W : rom_w_t := hace_rom_w;
  constant ROM_R : rom_r_t := hace_rom_r;

  type x_t   is array (0 to 9*PI-1) of unsigned(7 downto 0);
  type pm_t  is array (0 to NM-1) of signed(16 downto 0);
  type sm_t  is array (0 to PO-1) of signed(WS-1 downto 0);
  type acc_t is array (0 to PO-1) of signed(WA-1 downto 0);
  type pr_t  is array (0 to PO-1) of signed(WP-1 downto 0);
  type y_t   is array (0 to PO-1) of std_logic_vector(7 downto 0);

  signal vv, vs, vd : std_logic;
  signal ventana : std_logic_vector(9*BPP-1 downto 0);
  signal win : std_logic_vector(9*BPP-1 downto 0) := (others => '0');
  signal k   : integer range 0 to F := 0;     -- un valor de más: NI = 1 no deja
                                              -- el ig + 1 fuera de rango
  signal ig  : integer range 0 to NI := 0;
  signal og  : integer range 0 to NO := 0;
  signal act, prim, sof_w : std_logic := '0';
  -- etapas A, M, S, C, R1, R2, R3 y salida
  signal xa  : x_t := (others => (others => '0'));
  signal wk  : std_logic_vector(8*NM-1 downto 0) := (others => '0');
  signal pm  : pm_t := (others => (others => '0'));
  signal sm  : sm_t := (others => (others => '0'));
  signal acc : acc_t := (others => (others => '0'));
  signal pr, tr : pr_t := (others => (others => '0'));
  signal rq, rqc, rq1 : std_logic_vector(54*PO-1 downto 0) := (others => '0');
  signal col : std_logic_vector(8*CO-1 downto 0) := (others => '0');
  signal va, pra, ula, fina, sofa, vm, prm, ulm, finm, sofm : std_logic := '0';
  signal vs2, prs, uls, fins, sofs, vc, finc, sofc : std_logic := '0';
  signal v1, fin1, sof1, v2, fin2, sof2, v3, fin3, sof3 : std_logic := '0';
  signal oga, ogm, ogs, ogc, og1, og2 : integer range 0 to NO-1 := 0;
begin
  u_ventana : entity work.ventana3x3
    generic map (ANCHO => ANCHO, BPP => BPP)
    port map (clk => clk, rst => rst, val_e => val_e, sof_e => sof_e,
              pix_e => pix_e, val_s => vv, sof_s => vs, dentro => vd,
              ventana => ventana);

  -- secuenciador: guarda la ventana y recorre los F pasos k = og*NI + ig
  secuencia : process (clk)
  begin
    if rising_edge(clk) then
      if vv = '1' and vs = '1' then prim <= '1'; end if;
      if vv = '1' and vd = '1' then
        win <= ventana; k <= 0; ig <= 0; og <= 0; act <= '1';
        sof_w <= prim or vs; prim <= '0';
      elsif act = '1' then
        k <= 0 when k = F-1 else k + 1;
        ig <= 0 when ig = NI-1 else ig + 1;
        if ig = NI-1 then og <= 0 when og = NO-1 else og + 1; end if;
        if k = F-1 then act <= '0'; end if;
      end if;
      if rst = '1' then act <= '0'; prim <= '0'; end if;
    end if;
  end process;

  -- etapas A (elige canales y lee pesos), M (productos) y S (sumas y sesgo)
  amc : process (clk)
    variable b, n : integer;
    variable s : signed(WS-1 downto 0);
  begin
    if rising_edge(clk) then
      for g in 0 to NI-1 loop                       -- multiplexor del paso ig
        if ig = g then
          for p in 0 to PI-1 loop
            for j in 0 to 8 loop
              b := j*BPP + (g*PI + p)*8;
              xa(p*9 + j) <= unsigned(win(b+7 downto b));
            end loop;
          end loop;
        end if;
      end loop;
      wk <= ROM_W(k);
      pra <= '1' when ig = 0 else '0';
      ula <= '1' when ig = NI-1 else '0';
      fina <= '1' when k = F-1 else '0';
      oga <= og; sofa <= sof_w;
      va <= '0' when rst = '1' else act;
      for q in 0 to PO-1 loop
        for p in 0 to PI-1 loop
          for j in 0 to 8 loop
            n := (q*PI + p)*9 + j;
            pm(n) <= signed('0' & xa(p*9 + j)) * signed(wk(8*n+7 downto 8*n));
          end loop;
        end loop;
      end loop;
      prm <= pra; ulm <= ula; finm <= fina; sofm <= sofa; ogm <= oga;
      vm <= '0' when rst = '1' else va;
      for q in 0 to PO-1 loop
        s := (others => '0');
        for i in 0 to 9*PI-1 loop
          s := s + resize(pm(q*9*PI + i), WS);
        end loop;
        sm(q) <= s;
      end loop;
      rq <= ROM_R(ogm);
      prs <= prm; uls <= ulm; fins <= finm; sofs <= sofm; ogs <= ogm;
      vs2 <= '0' when rst = '1' else vm;
    end if;
  end process;

  -- etapa C (acumulador), R1-R3 (requantización, ReLU y saturación) y salida
  crq : process (clk)
    variable r : signed(WP-1 downto 0);
    variable d : integer;
    variable y : y_t;
  begin
    if rising_edge(clk) then
      for q in 0 to PO-1 loop
        if vs2 = '1' then
          if prs = '1' then
            acc(q) <= signed(rq(54*q+WA-1 downto 54*q)) + resize(sm(q), WA);
          else
            acc(q) <= acc(q) + resize(sm(q), WA);
          end if;
        end if;
        pr(q) <= acc(q) * signed('0' & rqc(54*q+47 downto 54*q+32));
        d := to_integer(unsigned(rq1(54*q+53 downto 54*q+48)));
        if d > 0 then tr(q) <= shift_right(pr(q), d - 1); end if;
        r := shift_right(tr(q) + 1, 1);
        if r < 0 then
          y(q) := x"00";
        elsif r > 255 then
          y(q) := x"FF";
        else
          y(q) := std_logic_vector(r(7 downto 0));
        end if;
      end loop;
      for o in 0 to CO-1 loop                       -- canal o = og2*PO + q
        if v2 = '1' and o / PO = og2 then
          col(8*o+7 downto 8*o) <= y(o mod PO);
        end if;
      end loop;
      rqc <= rq; rq1 <= rqc;
      finc <= fins; sofc <= sofs; ogc <= ogs;
      fin1 <= finc; sof1 <= sofc; og1 <= ogc;
      fin2 <= fin1; sof2 <= sof1; og2 <= og1;
      fin3 <= fin2; sof3 <= sof2;
      vc <= '0' when rst = '1' else vs2 and uls;
      v1 <= '0' when rst = '1' else vc;
      v2 <= '0' when rst = '1' else v1;
      v3 <= '0' when rst = '1' else v2 and fin2;
      if v3 = '1' then pix_s <= col; sof_s <= sof3; end if;
      val_s <= '0' when rst = '1' else v3;
    end if;
  end process;
end architecture;
