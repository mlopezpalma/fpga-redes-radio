library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity mod_qpsk is
    Generic (
        L : natural := 4
    );
    Port ( 
        clk     : in  STD_LOGIC;  
        rst     : in  STD_LOGIC;  
        d       : in  STD_LOGIC_VECTOR(1 downto 0);
        pide    : out STD_LOGIC;
        i       : out signed(15 downto 0);
        q       : out signed(15 downto 0);
        iq_val  : out STD_LOGIC
    );
end mod_qpsk;

architecture Behavioral of mod_qpsk is

    signal run   : STD_LOGIC;  
    signal ph    : natural range 0 to L - 1;
    signal xi    : signed(1 downto -2);
    signal xq    : signed(1 downto -2);

begin
    pide <= run and (ph = 0);

    process(clk)
    begin
        if rst = '1' then
            run   <= '0';
            ph    <= 0;
        else
            run   <= '1';
            if rising_edge(clk) then
                xv   <= run;
                if run then
                    ph <= (ph = L - 1) ? 0 : ph + 1;
                end if;
            end if;

            if pide = '1' and d(1) = '1' then
                xi <= -2.0;
            elsif pide = '1' and d(1) = '0' then
                xi <= 2.0;
            else
                xi <= 0;
            end if;

            if pide = '1' and d(0) = '1' then
                xq <= -2.0;
            elsif pide = '1' and d(0) = '0' then
                xq <= 2.0;
            else
                xq <= 0;
            end if;

        end if;
    end process;

    u_i: entity work.fir_ts(rtl)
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
            x   => xi,
            x_val => xv,
            y   => i,
            y_val => iq_val
        );

    u_q: entity work.fir_ts(rtl)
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
            x   => xq,
            x_val => xv,
            y   => q
        );

end Behavioral;
