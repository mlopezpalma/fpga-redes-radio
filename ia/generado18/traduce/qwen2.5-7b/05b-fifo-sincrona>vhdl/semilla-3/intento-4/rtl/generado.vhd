library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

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
        lee   : in  std_logic;       -- lee (se ignora si vacia)
        dout  : out signed(W-1 downto 0);      -- el dato leído, un ciclo después
        valido: out std_logic;      -- dout es nuevo en este ciclo
        llena : out std_logic;
        vacia : out std_logic;
        ocupacion: out unsigned(AW+1 downto 0)
    );
end entity fifo_sincrona;

architecture Behavioral of fifo_sincrona is
    type mem_type is array (0 to (2**AW)-1) of signed(W-1 downto 0);
    signal mem : mem_type;
    signal pe, pl : unsigned(AW+1 downto 0);

begin

    llena <= '1' when pe = (pl - 1) else '0';
    vacia <= '1' when pe = pl else '0';
    ocupacion <= (pe - pl) mod (2**(AW+1));

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                pe     <= to_unsigned(0, AW+2);
                pl     <= to_unsigned(0, AW+2);
                valido <= '0';
            else
                -- Verifica si la escritura está permitida y actualiza el memory buffer
                if esc = '1' and llena = '0' then
                    mem(to_integer(pe(AW-1 downto 0))) <= din;
                    pe <= pe + 1;
                end if;

                -- Verifica si la lectura está permitida y actualiza las salidas
                if lee = '1' and vacia = '0' then
                    dout <= mem(to_integer(pl(AW-1 downto 0)));
                    pl <= pl + 1;
                    valido <= '1';
                else
                    valido <= '0';
                end if;
            end if;
        end if;
    end process;

end architecture Behavioral;
