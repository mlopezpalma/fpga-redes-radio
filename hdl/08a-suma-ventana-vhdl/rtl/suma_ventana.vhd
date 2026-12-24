-- Suma de ventana en VHDL-2008: la misma entidad que suma_ventana.sv.
-- y[n] = x[n] + ... + x[n-N+1]; ARQ: 0 cadena, 1 árbol, 2 segmentado.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.suma_ventana_pkg.all;

entity suma_ventana is
  generic (
    W   : positive := 12;   -- bits de cada muestra
    N   : positive := 8;    -- muestras de la ventana (N >= 2)
    ARQ : natural  := 2);   -- 0 cadena, 1 árbol, 2 árbol segmentado
  port (
    clk     : in  std_logic;
    rst     : in  std_logic;
    ent_val : in  std_logic;                        -- hay muestra en x
    x       : in  signed(W-1 downto 0);
    sal_val : out std_logic;                        -- hay suma en y
    y       : out signed(W + clog2(N) - 1 downto 0));
end entity;

architecture rtl of suma_ventana is
  constant L  : natural  := clog2(N);   -- niveles del árbol
  constant WS : positive := W + L;      -- bits de la suma
  constant H  : positive := 2**L;       -- hojas: N redondeado a 2^L
  type muestras_t is array (0 to N-1) of signed(W-1 downto 0);
  type nodos_t is array (0 to H-1) of signed(WS-1 downto 0);
  type arbol_t is array (0 to L) of nodos_t;
  signal v     : muestras_t;            -- v(0): la muestra más reciente
  signal val0  : std_logic;
  signal suma  : signed(WS-1 downto 0); -- la suma de las N muestras
  signal val_s : std_logic;             -- su validez
begin
  -- registro de desplazamiento
  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        v    <= (others => (others => '0'));
        val0 <= '0';
      else
        val0 <= ent_val;
        if ent_val = '1' then
          v <= x & v(0 to N-2);
        end if;
      end if;
    end if;
  end process;

  cadena : if ARQ = 0 generate
    -- N-1 sumadores en fila, escritos como un bucle sobre una variable
    process (all)
      variable p : signed(WS-1 downto 0);
    begin
      p := resize(v(0), WS);
      for i in 1 to N-1 loop
        p := p + v(i);
      end loop;
      suma <= p;
    end process;
    val_s <= val0;

  else generate
    -- s(i)(j): nodo j del nivel i, guardado en WS bits; vale W + i bits
    signal s   : arbol_t;
    signal val : std_logic_vector(0 to L);
  begin
    hojas : process (all)
    begin
      for j in 0 to H-1 loop
        s(0)(j) <= resize(v(j mod N), WS) when j < N else (others => '0');
      end loop;
    end process;
    val(0) <= val0;

    niveles : for i in 1 to L generate   -- i, no l: VHDL no distingue l de L
      function nodo(a, b : signed) return signed is   -- suma de W + i bits
      begin
        return resize(resize(a(W+i-2 downto 0), W+i) + b(W+i-2 downto 0), WS);
      end function;
    begin
      registrado : if ARQ = 2 generate
        process (clk)
        begin
          if rising_edge(clk) then
            for j in 0 to H/2**i - 1 loop
              s(i)(j) <= nodo(s(i-1)(2*j), s(i-1)(2*j+1));
            end loop;
            val(i) <= '0' when rst = '1' else val(i-1);
          end if;
        end process;
      else generate
        process (all)
        begin
          for j in 0 to H/2**i - 1 loop
            s(i)(j) <= nodo(s(i-1)(2*j), s(i-1)(2*j+1));
          end loop;
        end process;
        val(i) <= val(i-1);
      end generate;
    end generate;

    suma  <= s(L)(0);
    val_s <= val(L);
  end generate;

  -- registro de salida
  process (clk)
  begin
    if rising_edge(clk) then
      sal_val <= '0' when rst = '1' else val_s;
      y <= suma;
    end if;
  end process;
end architecture;
