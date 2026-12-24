library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity media_exp is
    Generic (
        W       : integer := 16;           -- bits de x e y, con signo
        K       : integer := 4;            -- alfa = 2^-K
        G       : integer := 4             -- bits de guarda (fracción de acc)
    );
    Port (
        clk     : in STD_LOGIC;
        rst     : in STD_LOGIC;
        x       : in signed(W-1 downto -W);
        x_val   : in STD_LOGIC;
        y       : out signed(W-1 downto -W);
        y_val   : out STD_LOGIC
    );
end media_exp;

architecture Behavioral of media_exp is

    signal acc : signed(W+G-1 downto -W-G) := (others => '0');  -- y·2^G, entre MIN·2^G y MAX·2^G
    signal v1  : STD_LOGIC                     := '0';

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                acc   <= (others => '0');
                v1    <= '0';
                y_val <= '0';
            else
                if x_val = '1' then
                    acc <= acc + (signed(dif(W+G downto G)) srl K);  -- srl aritmético: dif es signed
                end if;
                v1    <= x_val;
                y_val <= v1;
            end if;

            y <= red(G-1 downto -W) after 2 ns;                     -- redondeo al más cercano

        end if;
    end process;

    -- calcula el valor de dif
    dif : entity work.substract
        generic map (
            W => W + G + 1, 
            K => K,
            R => 0
        )
        port map(
            clk => clk,
            rst => rst,
            x   => std_logic_vector(x(W-1 downto -W)) & (G+1 downto 1 => '0'),
            y   => acc,
            z   => dif
        );

    -- calcula el valor de red
    red : entity work.add
        generic map (
            W => W + G, 
            K => G-1,
            R => 1
        )
        port map(
            clk => clk,
            rst => rst,
            x   => acc,
            y   => (others => '0'),
            z   => red(G-1 downto -W)
        );

end Behavioral;

library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity substract is
    Generic (
        W       : integer;           -- bits de x e y, con signo
        K       : integer;            -- alfa = 2^-K
        R       : integer := 0        -- cantidad de bits de redondeo
    );
    Port (
        clk     : in STD_LOGIC;
        rst     : in STD_LOGIC;
        x       : in signed(W-1 downto -W);
        y       : in signed(W-1 downto -W);
        z       : out signed(W+K-1 downto -W-K)
    );
end substract;

architecture Behavioral of substract is

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                z <= (others => '0');
            else
                z <= signed(std_logic_vector(x(W-1 downto -W)) srl K) - y;
            end if;
        end if;
    end process;

end Behavioral;

library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity add is
    Generic (
        W       : integer;           -- bits de x e y, con signo
        K       : integer := 0;       -- cantidad de bits de redondeo
        R       : integer := 0        -- cantidad de bits de redondeo
    );
    Port (
        clk     : in STD_LOGIC;
        rst     : in STD_LOGIC;
        x       : in signed(W-1 downto -W);
        y       : in signed(W-1 downto -W);
        z       : out signed(W+K-1 downto -W-K)
    );
end add;

architecture Behavioral of add is

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                z <= (others => '0');
            else
                z <= x + y;
            end if;
        end if;
    end process;

end Behavioral;

library IEEE;
use IEEE.STD_LOGIC;
use std.textio.all;

entity file_reader is
    Port (
        clk     : in STD_LOGIC;
        rst     : in STD_LOGIC;
        file    : out text;
        done    : out STD_LOGIC
    );
end file_reader;

architecture Behavioral of file_reader is

    FILE f: TEXT open READ_MODE is "media.hex";

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                -- reset the file reader
            else
                -- read from the file
            end if;
        end if;
    end process;

end Behavioral;

library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;
use std.textio.all;

entity main is
    Port (
        clk     : in STD_LOGIC;
        rst     : in STD_LOGIC;
        x       : out signed(15 downto -16);
        y       : out signed(15 downto -16)
    );
end main;

architecture Behavioral of main is

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                -- reset the media_exp entity
            else
                -- read from the file and pass it to the media_exp entity
            end if;
        end if;
    end process;

end Behavioral;
