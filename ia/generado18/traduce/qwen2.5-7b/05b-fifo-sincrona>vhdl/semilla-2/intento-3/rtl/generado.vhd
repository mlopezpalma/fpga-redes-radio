library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.numeric_std.ALL;
use std.textio.ALL;

entity fifo_sincrona is
    generic (
        W  : natural := 8;           -- bits por palabra
        AW : natural := 4            -- bits de dirección: 2^AW palabras
    );
    port (
        clk   : in  std_logic;
        rst   : in  std_logic;
        esc   : in  std_logic;       -- escribe din (se ignora si llena)
        din   : in  signed(W-1 downto 0);
        lee   : in  std_logic;       -- lee (se lee un dato, se ignora si vacía)
        dout  : out signed(W-1 downto 0);      -- el dato leído, un ciclo después
        valido: out std_logic;      -- dout es nuevo en este ciclo
        llena : out std_logic;
        vacia : out std_logic;
        ocupacion: out unsigned(AW+1 downto 0)
    );
end fifo_sincrona;

architecture Behavioral of fifo_sincrona is
    type mem_type is array (0 to (2**AW)-1) of signed(W-1 downto 0);
    signal mem : mem_type := (others => to_signed(0, W));
    signal pe, pl : unsigned(AW+1 downto 0) := to_unsigned(0, AW+2);

begin
    llena <= '1' when (pe = not pl and pl /= "0000") else '0';
    vacia <= '1' when (pl = pe) else '0';

    dout <= mem(to_integer(pl)) after 1 ns;
    valido <= lee and not vacia;

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                pe <= to_unsigned(0, AW+2);
                pl <= to_unsigned(0, AW+2);
                valido <= '0';
            else
                pe <= pe + (unsigned'(esc and not llena));
                pl <= pl + (unsigned'(lee and not vacia));
                if esc = '1' then
                    mem(to_integer(pe(AW-1 downto 0))) <= din;
                end if;
            end if;
        end if;
    end process;

end Behavioral;
