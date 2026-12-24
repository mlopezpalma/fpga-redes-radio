library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity biquad is
  generic (
    W      : integer := 16;         -- bits de x e y
    C      : integer := 18          -- bits de los coeficientes
  );
  port (
    clk   : in  std_logic;
    rst   : in  std_logic;          -- borra los estados y la validez
    val_ent: in  std_logic;         -- hay muestra a la entrada
    x     : in  signed(W-1 downto 0);
    b0, b1, b2, a1, a2 : in  signed(C-1 downto 0);
    modo  : in  std_logic;          -- 0 redondea, 1 trunca hacia 0
    re    : in  std_logic;          -- realimentación del error
    sat   : in  std_logic;          -- 1 satura, 0 da la vuelta
    val_sal: out std_logic;
    y     : out signed(W-1 downto 0);         -- y[n], que es también y[n-1]
    desb  : out std_logic             -- y no cabía en W bits
  );
end entity biquad;

architecture behav of biquad is
  constant FC : integer := C - 2;                -- bits fraccionarios de los coef.
  constant WA : integer := W + C + 3;            -- cinco productos sin desbordar
  constant WS : integer := WA + 1 - FC;          -- bits que quedan tras redondear

  signal x0, x1, x2 : signed(W-1 downto 0);
  signal v1, v2      : std_logic;
  signal ff          : signed(WA-1 downto 0);
  signal y2          : signed(W-1 downto 0);
  signal e1, e2      : signed(FC+1 downto 0);
  signal ef          : signed(WA-1 downto 0);
  signal acc         : signed(WA-1 downto 0);
  signal desv        : signed(WA+1 downto 0);
  signal suma        : signed(WS-1 downto 0);
  signal e           : signed(FC+1 downto 0);
  signal fuera       : std_logic;

begin
  -- etapa 1: línea de retardo de la entrada x[n], x[n-1], x[n-2]
  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        x0 <= to_signed(0, W);
        x1 <= to_signed(0, W);
        x2 <= to_signed(0, W);
      elsif val_ent = '1' then
        x0 <= x;
        x1 <= x0;
        x2 <= x1;
      end if;
    end if;
  end process;

  -- etapa 2: parte no recursiva (tres productos), fuera del lazo
  process (clk)
  begin
    if rising_edge(clk) then
      if v1 = '1' then
        ff <= b0 * x0 + b1 * x1 + b2 * x2;
      end if;
      v2 <= rst or val_ent;
    end if;
  end process;

  -- etapa 3: el lazo. y[n-1] = y; y[n-2] = y2; e1, e2 errores anteriores
  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        y <= to_signed(0, W);
        y2 <= to_signed(0, W);
        e1 <= to_signed(0, FC+1);
        e2 <= to_signed(0, FC+1);
        desb <= '0';
      elsif v2 = '1' then
        acc  <= ff - a1 * y - a2 * y2 + ef;
        desv <= (acc(WA-1) ? to_signed((2**FC) - 1, WA+1) : to_signed(0, WA+1));
        suma <= resize(acc + desv, WS);
        e    <= signed(resize(suma(FC+1 downto 0), FC+2)) - signed(desv(FC+1 downto 0));
        y    <= (suma(WS-1) ? to_signed(-1, W) : to_signed((2**(W-1)), W)) when out_of_range and sat = '1' else suma(W-1 downto 0);
        y2   <= y;
        e1   <= e;
        e2   <= e1;
        desb <= (suma(WS-1) ? '1' : '0');
      end if;
    end if;
  end process;

  val_sal <= rst or v2;

end architecture behav;
