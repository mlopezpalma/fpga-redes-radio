library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use std.textio.all;

entity mod_qpsk is
    generic (
        L : integer := 4
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        d : in unsigned(1 downto 0);
        pide : out std_logic;
        i : out signed(15 downto 0);
        q : out signed(15 downto 0);
        iq_val : out std_logic
    );
end mod_qpsk;

architecture Behavioral of mod_qpsk is
    signal run : std_logic := '0';
    signal ph : unsigned(log2ceil(L) - 1 downto 0) := (others => '0');
    signal xi, xq : signed(1 downto 0);
    signal xv : std_logic := '0';

begin
    pide <= run and (ph = to_unsigned(0, ph'length));

    process(clk)
        file rrc_tx_hex : text open read_mode is "rrc_tx.hex";
        variable line_data : line;
        variable y_i, y_q : signed(21 downto 0);
        variable y_val : std_logic := '0';
    begin
        if rising_edge(clk) then
            if rst = '1' then
                run <= '0';
                ph <= (others => '0');
                xv <= '0';
            else
                run <= '1';
                xv <= run;
                if run then
                    ph <= ph + 1;
                end if;
            end if;

            xi <= (d(1) ? -2 downto 0 : 2 downto 0);
            xq <= (d(0) ? -2 downto 0 : 2 downto 0);

            for i in 0 to L-1 loop
                if run and ph = to_unsigned(i, ph'length) then
                    read(line(rrc_tx_hex, line_data));
                    hread(y_i, line_data);
                    hread(y_q, line_data);
                    y_val := '1';
                    exit;
                end if;
            end loop;

            i <= (y_i(20 downto 5)) - (2**16);
            q <= (y_q(20 downto 5)) - (2**16);
        end if;
    end process;

    iq_val <= y_val;

end Behavioral;
