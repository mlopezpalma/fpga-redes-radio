library IEEE;
use IEEE.STD_LOGIC.ALL;
use IEEE.NUMERIC_STD.ALL;

entity pid is
    Generic (
        W      : natural := 16;         -- bits de cons, med y u
        C      : natural := 18;         -- bits de las ganancias
        F      : natural := 12;         -- bits fraccionarios de las ganancias
        FD     : natural := 2;          -- filtro de la derivada: α = 2^-FD
        UMAX   : integer range -32768 to 32767 := 1000;  -- límite de la salida
        WA     : natural := 48           -- bits del integrador
    );
    Port (
        clk      : in STD_LOGIC;
        rst      : in STD_LOGIC;
        en       : in STD_LOGIC;
        aw       : in STD_LOGIC;
        cons     : in signed(W-1 downto 0);
        med      : in signed(W-1 downto 0);
        kp       : in signed(C-1 downto 0);
        ki       : in signed(C-1 downto 0);
        kd       : in signed(C-1 downto 0);
        u        : out signed(W-1 downto 0);
        sat      : out STD_LOGIC;
        val      : out STD_LOGIC
    );
end pid;

architecture Behavioral of pid is

    constant WP : natural := W + 1 + C;   -- bits de un producto

    signal e, de     : signed(W-1 downto 0);
    signal med_ant   : signed(W-1 downto 0);
    signal prod      : signed(WP-1 downto 0);
    signal pt        : signed(WP-1 downto 0);
    signal acc       : signed(WA-1 downto 0);
    signal dfil      : signed(WP+1 downto 0);  -- filtro de kd·de
    signal sat_alto, sat_bajo : STD_LOGIC;
    signal fase        : unsigned(4 downto 0);

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                e <= (others => '0');
                de <= (others => '0');
                med_ant <= (others => '0');
                prod <= (others => '0');
                pt <= (others => '0');
                acc <= (others => '0');
                dfil <= (others => '0');
                u <= (others => '0');
                fase <= (others => '0');
                sat <= '0';
                sat_alto <= '0';
                sat_bajo <= '0';
                val <= '0';

            else
                if en = '1' and unsigned(fase) = 0 then
                    e <= cons - med;
                    de <= med_ant - med;   -- derivada de −med
                    med_ant <= med;

                elsif rising_edge(clk) then

                    case unsigned(fase) is
                        when 1 =>
                            prod <= signed(prod) + (signed(e) * signed(kp));
                        when 2 =>
                            if aw = '1' then
                                acc <= signed(acc) + signed(prod);
                            else
                                acc <= signed(acc) + (signed(prod) + (signed(e) * signed(ki)));
                            end if;
                        when 3 =>
                            dfil <= std_logic_vector(signed(dfil) + ((signed(prod) - signed(dfil)) srl FD));
                    end case;

                end if;

                if unsigned(fase) = 4 then

                    if signed(pt(WP+1 downto WP-F+1)) > UMAX then
                        u <= UMAX;
                        sat_alto <= '1';
                        sat_bajo <= '0';

                    elsif signed(pt(WP+1 downto WP-F+1)) < -UMAX then
                        u <= -UMAX;
                        sat_alto <= '0';
                        sat_bajo <= '1';

                    else
                        u <= signed(pt(WP+1 downto WP-F+1));
                        sat_alto <= '0';
                        sat_bajo <= '0';
                    end if;

                    sat <= (signed(pt(WP+1 downto WP-F+1)) > UMAX) or (signed(pt(WP+1 downto WP-F+1)) < -UMAX);

                end if;
            end if;
        end if;
    end process;

end Behavioral;
