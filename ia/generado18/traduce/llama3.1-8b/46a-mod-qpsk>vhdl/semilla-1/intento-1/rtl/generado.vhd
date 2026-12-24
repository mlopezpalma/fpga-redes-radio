library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity mod_qpsk is
    Generic (
        L : natural := 4 -- muestras por símbolo
    );
    Port (
        clk     : in STD_LOGIC;
        rst     : in STD_LOGIC;
        d       : in STD_LOGIC_VECTOR (1 downto 0); -- símbolo: se lee cuando pide = '1'
        pide    : out STD_LOGIC; -- '1' si está leyendo un símbolo
        i       : out signed (15 downto -16);
        q       : out signed (15 downto -16);
        iq_val  : out STD_LOGIC
    );
end mod_qpsk;

architecture Behavioral of mod_qpsk is

    signal run      : STD_LOGIC; -- '1' desde el primer ciclo sin reset
    signal ph       : unsigned ((L-1) downto 0); -- posición dentro del símbolo
    signal xi, xq   : signed (15 downto -16); -- -2**15 a +2**15-1
    signal xv       : STD_LOGIC;

begin

    pide <= run and (ph = to_unsigned(0, ph'length));

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                run      <= '0';
                ph       <= (others => '0');
                xv       <= '0';
            else
                run      <= '1';
                xv       <= run;
                if run = '1' then
                    ph <= (ph = to_unsigned(L-1, L) ? 0 : ph + 1);
                end if;
            end if;

            -- mapeo Gray en el ciclo del símbolo; ceros en los L−1 siguientes
            xi <= pide ? (d(1) ? -2**15 : 2**15-1) : to_signed(0, xi'length);
            xq <= pide ? (d(0) ? -2**15 : 2**15-1) : to_signed(0, xq'length);
        end if;
    end process;

    -- RRC de 25 tomas, beta = 0,35, coeficientes de modelo.py (rrc_tx.hex)
    u_i: entity work.fir_ts
        generic map (
            N => 25,
            WX => 2,
            WC => 18,
            FRAC => 4,
            WA => 21,
            WO => 16,
            SIMETRICO => '1',
            COEF => "rrc_tx.hex"
        )
        port map (
            clk => clk,
            rst => rst,
            x   => xi,
            x_val => xv,
            y   => i,
            y_val => iq_val
        );

    u_q: entity work.fir_ts
        generic map (
            N => 25,
            WX => 2,
            WC => 18,
            FRAC => 4,
            WA => 21,
            WO => 16,
            SIMETRICO => '1',
            COEF => "rrc_tx.hex"
        )
        port map (
            clk => clk,
            rst => rst,
            x   => xq,
            x_val => xv,
            y   => q,
            y_val => open
        );
end Behavioral;
