library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pid is
    generic (
        W    : natural := 16;            -- bits de cons, med y u
        C    : natural := 18;            -- bits de las ganancias
        F    : natural := 12;            -- bits fraccionarios de las ganancias
        FD   : natural := 2;             -- filtro de la derivada: α = 2^-FD
        UMAX : integer := 1000;          -- límite de la salida
        WA   : natural := 48             -- bits del integrador
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        en  : in std_logic;
        aw  : in std_logic;
        cons: in signed(W-1 downto 0);
        med : in signed(W-1 downto 0);
        kp  : in signed(C-1 downto 0);
        ki  : in signed(C-1 downto 0);
        kd  : in signed(C-1 downto 0);
        u   : out signed(W-1 downto 0);
        sat : out std_logic;
        val : out std_logic
    );
end entity pid;

architecture behavioral of pid is
    constant WP : natural := W + C + 1;              -- bits de un producto
    constant L  : signed(WA-1 downto 0) := to_signed(UMAX, WA) sll F;

    signal e       : signed(W+1 downto 0);
    signal de      : signed(W+1 downto 0);
    signal med_ant : signed(W-1 downto 0);
    signal prod    : signed(WP-1 downto 0);
    signal pt      : signed(WA+1 downto 0);
    signal acc     : signed(WA-1 downto 0);
    signal dfil    : signed(WP+1 downto 0);
    signal sat_alto: std_logic;
    signal sat_bajo: std_logic;
    signal fase    : unsigned(4 downto 0);

    signal ma      : signed(W+1 downto 0);
    signal mb      : signed(C-1 downto 0);
    signal suma    : signed(WA+1 downto 0);
    signal acc_n   : signed(WA-1 downto 0);
begin
    -- Un multiplicador: kp·e, ki·e y kd·de en tres ciclos seguidos
    process (clk)
    begin
        if rising_edge(clk) then
            ma <= (fase(2) ? de : e);
            mb <= (fase(0) ? to_signed(kp, C) : 
                   (fase(1) ? to_signed(ki, C) : to_signed(kd, C)));
        end if;
    end process;

    -- Integración condicional: no integra si empujaría más allá del límite
    e_pos  <= not(e(W)) and (e /= 0);
    para   <= aw and ((sat_alto and e_pos) or (sat_bajo and e(W)));
    acc_n  <= (para ? acc : 
               (aw and (suma > L)) ? L :
               (aw and (suma < -L)) ? -L : suma);

    -- Salida: suma de las tres partes, redondeo y saturación
    v  <= pt + acc + dfil;
    vr <= signed(unsigned(v) + to_signed(2**(F-1), W+2)) >> F;

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                e       <= (W+1 downto 0 => '0');
                de      <= (W+1 downto 0 => '0');
                med_ant <= (W-1 downto 0 => '0');
                prod    <= (WP-1 downto 0 => '0');
                pt      <= (WA+1 downto 0 => '0');
                acc     <= (WA-1 downto 0 => '0');
                dfil    <= (WP+1 downto 0 => '0');
                u       <= (W-1 downto 0 => '0');
                fase    <= (5 downto 0 => '0');
                sat     <= '0';
                sat_alto<= '0';
                sat_bajo<= '0';
                val     <= '0';
            else
                fase <= {fase(3 downto 0), en and (fase = 0)};
                val  <= fase(4);
                if en and (fase = 0) then          -- ciclo 0: error y diferencia
                    e       <= cons - med;
                    de      <= med_ant - med;       -- derivada de −med
                    med_ant <= med;
                end if;
                if (fase(2 downto 0) /= 0) then   -- ciclos 1 a 3: productos
                    prod <= ma * mb;
                end if;
                if fase(1) then pt  <= prod;           -- kp·e
                end if;
                if fase(2) then acc <= acc_n;          -- + ki·e
                end if;
                if (fase(3)) then                    -- filtro de kd·de
                    dfil <= dfil + ((prod - dfil) >> FD);
                end if;
                if fase(4) then                      -- ciclo 5: salida
                    if vr > UMAX then begin
                        u <= to_signed(UMAX, W);   sat_alto <= '1';  sat_bajo <= '0';
                    elsif vr < -UMAX then begin
                        u <= to_signed(-UMAX, W);  sat_alto <= '0';  sat_bajo <= '1';
                    else
                        u <= vr(W-1 downto 0);  sat_alto <= '0';  sat_bajo <= '0';
                    end if;
                    sat <= (vr > UMAX) or (vr < -UMAX);
                end if;
            end if;
        end if;
    end process;
end architecture behavioral;
