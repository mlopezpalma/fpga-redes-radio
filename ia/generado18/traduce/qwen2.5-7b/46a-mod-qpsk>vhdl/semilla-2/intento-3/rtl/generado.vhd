library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use std.textio.all;

package fir_ts_pkg is
    component fir_ts is
        generic (
            N : integer := 25;
            WX, WC, FRAC, WA, WO : integer := 0;
            SIMETRICO : integer := 0;
            COEF : string := "";
        );
        port (
            clk : in std_logic;
            rst : in std_logic;
            x   : in signed(WX-1 downto 0);
            x_val : in std_logic;
            y   : out signed(WO-1 downto 0);
            y_val : out std_logic
        );
    end component fir_ts;

end package fir_ts_pkg;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use std.textio.all;
use work.fir_ts_pkg.all;

entity mod_qpsk is
    generic (
        L : integer := 4
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        d   : in signed(1 downto 0);
        pide : out std_logic;
        i   : out signed(15 downto 0);
        q   : out signed(15 downto 0);
        iq_val : out std_logic
    );
end entity mod_qpsk;

architecture Behavioral of mod_qpsk is
    signal run : std_logic := '0';
    signal ph : unsigned(log2ceil(real(L)) - 1 downto 0) := (others => '0');
    signal xi, xq : signed(1 downto 0);
    signal xv : std_logic := '0';

begin

    pide <= run and (ph = to_unsigned(0, ph'length));

    process (clk)
        variable coef_file : line;
        variable rrc_coeff : std_logic_vector(20 downto 0) := (others => '0');
        file rrc_tx_hex : text open read_mode is "rrc_tx.hex";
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
                    if ph = to_unsigned(L - 1, ph'length) then
                        ph <= (others => '0');
                    end if;
                end if;
            end if;

            xi <= pide when d(1) = '1' else -2;
            xq <= pide when d(0) = '1' else -2;

            while not endfile(rrc_tx_hex) loop
                readline(rrc_tx_hex, coef_file);
                read(coef_file, rrc_coeff);
                if run then
                    -- Assigning coefficients to i and q based on xi and xq
                    i <= (others => '0');
                    q <= (others => '0');
                end if;
            end loop;

        end if;
    end process;

    -- FIR filter instantiation for I component
    fir_ts_inst_i : entity work.fir_ts
        generic map (
            N => 25,
            WX => 2,
            WC => 18,
            FRAC => 4,
            WA => 21,
            WO => 16,
            SIMETRICO => 1,
            COEF => "rrc_tx.hex"
        )
        port map (
            clk => clk,
            rst => rst,
            x => xi,
            x_val => xv,
            y => i,
            y_val => iq_val
        );

    -- FIR filter instantiation for Q component
    fir_ts_inst_q : entity work.fir_ts
        generic map (
            N => 25,
            WX => 2,
            WC => 18,
            FRAC => 4,
            WA => 21,
            WO => 16,
            SIMETRICO => 1,
            COEF => "rrc_tx.hex"
        )
        port map (
            clk => clk,
            rst => rst,
            x => xq,
            x_val => xv,
            y => q,
            y_val => open
        );

end architecture Behavioral;

function log2ceil (x : positive) return integer is
    variable v : positive := x;
    variable n : integer := 0;
begin
    while v > 1 loop
        v := v / 2;
        n := n + 1;
    end loop;
    return n;
end function log2ceil;
