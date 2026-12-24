library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity fifo_sincrona is
  generic (
    W   : natural := 8;           -- bits por palabra
    AW  : natural := 4            -- bits de dirección: 2^AW palabras
  );
  port (
    clk : in std_logic;
    rst : in std_logic;
    esc : in std_logic;          -- escribe din (se ignora si llena)
    din : in std_logic_vector(W-1 downto 0);
    lee : in std_logic;          -- lee (se ignora si vacia)
    dout: out std_logic_vector(W-1 downto 0);      -- el dato leído, un ciclo después
    valido: out std_logic;       -- dout es nuevo en este ciclo
    llena: out std_logic;
    vacia: out std_logic;
    ocupacion: out std_logic_vector(AW+1 downto 0)
  );
end entity fifo_sincrona;

architecture behavioral of fifo_sincrona is
  type mem_type is array(0 to (2**AW)-1) of std_logic_vector(W-1 downto 0);
  signal mem : mem_type;
  signal pe, pl : unsigned(AW+1 downto 0);

begin

  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        pe     <= to_unsigned(0, pe'length);
        pl     <= to_unsigned(0, pl'length);
        valido <= '0';
      else
        if esc and not llena(pe) then
          mem(to_integer(pe)) <= din;
          pe <= pe + 1;
        end if;

        if lee and not vacia(pl) then
          dout <= mem(to_integer(pl));
          pl <= pl + 1;
          valido <= '1';
        else
          valido <= '0';
        end if;

        llena <= (pe = (not pl and pl));
        vacia <= (pe = pl);
        ocupacion <= std_logic_vector(pe - pl);                      -- módulo 2^(AW+1)
      end if;
    end if;
  end process;

end architecture behavioral;
