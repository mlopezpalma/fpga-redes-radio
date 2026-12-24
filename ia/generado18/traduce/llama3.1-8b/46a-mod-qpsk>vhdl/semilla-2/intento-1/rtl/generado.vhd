library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity mod_qpsk is
    generic (
        L : natural := 4 -- muestras por símbolo
    );
    port (
        clk     : in  std_logic;         -- reloj
        rst     : in  std_logic;         -- reset síncrono
        d       : in  std_logic_vector(1 downto 0);  -- símbolo: se lee cuando pide = 1
        pide    : out std_logic;         -- 1 si el módulo requiere un nuevo símbolo
        i       : out signed(15 downto -16);  -- componente in-phase
        q       : out signed(15 downto -16);  -- componente quadratura
        iq_val  : out std_logic          -- valor de salida del IQ en el ciclo actual
    );
end mod_qpsk;

architecture Behavioral of mod_qpsk is

    signal run : std_logic;               -- 1 desde el primer ciclo sin reset
    signal ph : unsigned($clog2(L)-1 downto 0);              -- posición dentro del símbolo
    signal xi, xq : signed(1 downto -2);             -- −1, 0 o +1
    signal xv : std_logic;                             -- valor de salida en el ciclo actual

begin

    pide <= run and (ph = to_unsigned(0, $clog2(L)));

    process(clk)
        variable f : file_type;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                run <= '0';
                ph  <= (others => '0');
                xv  <= '0';
            else
                run <= '1';
                xv  <= run;
                if run = '1' then
                    ph <= (ph + 1) when ph /= to_unsigned(L - 1, $clog2(L)) else (others => '0');
                end if;

                -- mapeo Gray en el ciclo del símbolo; ceros en los L−1 siguientes
                xi <= signed(d(1) & d(0)) when pide = '1' else to_signed(0, 3);
                xq <= signed(d(1) & d(0)) when pide = '1' else to_signed(0, 3);

            end if;
        end if;

        -- RRC de 25 tomas, beta = 0,35, coeficientes de modelo.py (rrc_tx.hex)
        file_open(f, "rrc_tx.hex", read_mode);
        for i in 1..25 loop
            declare
                line_str : string(1 to 18);
                x_val    : std_logic;
            begin
                readline(f, line_str);
                x_val := line_str(1) /= ' ';
                if x_val = xv then
                    xi <= signed(line_str(2*i-1) & line_str(2*i));
                end if;
            end declare;
        end loop;

        -- RRC de 25 tomas, beta = 0,35, coeficientes de modelo.py (rrc_tx.hex)
        file_open(f, "rrc_tx.hex", read_mode);
        for i in 1..25 loop
            declare
                line_str : string(1 to 18);
                x_val    : std_logic;
            begin
                readline(f, line_str);
                x_val := line_str(1) /= ' ';
                if x_val = xv then
                    xq <= signed(line_str(2*i-1) & line_str(2*i));
                end if;
            end declare;
        end loop;

    end process;

    iq_val <= xv;

end Behavioral;
