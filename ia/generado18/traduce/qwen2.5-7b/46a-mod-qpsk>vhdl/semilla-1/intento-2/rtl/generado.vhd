library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity mod_qpsk is
    generic (
        L : natural := 4 -- muestras por símbolo
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        d : in signed(1 downto 0);
        pide : out std_logic;
        i : out signed(15 downto 0);
        q : out signed(15 downto 0);
        iq_val : out std_logic
    );
end entity mod_qpsk;

architecture behavior of mod_qpsk is

    signal run : std_logic := '0';
    signal ph : unsigned(log2(L) - 1 downto 0) := (others => '0');
    signal xi, xq : signed(15 downto 0);
    signal xv : std_logic;

    type fir_ts_t is record
        clk : in std_logic;
        rst : in std_logic;
        x : in signed(15 downto 0);
        x_val : in std_logic;
        y : out signed(15 downto 0);
        y_val : out std_logic;
    end record;

    component fir_ts
        generic (
            N : natural := 25; -- número de coeficientes
            WX : natural := 2; -- ancho en bits del multiplicador
            WC : natural := 18; -- ancho en bits de los coeficientes
            FRAC : natural := 4; -- ancho en bits fraccionario
            WA : natural := 21; -- ancho en bits del acumulador
            WO : natural := 16; -- ancho en bits de la salida
            SIMETRICO : natural := 1; -- 0 para no simétrico, 1 para simétrico
            COEF : string := "rrc_tx.hex" -- archivo de coeficientes
        );
        port (
            clk : in std_logic;
            rst : in std_logic;
            x : in signed(15 downto 0);
            x_val : in std_logic;
            y : out signed(15 downto 0);
            y_val : out std_logic
        );
    end component;

begin

    pide <= run and (ph = to_unsigned(0, ph'length));

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                run <= '0';
                ph <= (others => '0');
                xv <= '0';
            else
                run <= '1';
                xv <= run;
                if run = '1' then
                    ph <= ph + 1;
                end if;
            end if;

            xi <= pide ? (d(1) ? to_signed(-1, 16) : to_signed(1, 16)) : to_signed(0, 16);
            xq <= pide ? (d(0) ? to_signed(-1, 16) : to_signed(1, 16)) : to_signed(0, 16);
        end if;
    end process;

    u_i : fir_ts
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

    u_q : fir_ts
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

end architecture behavior;
