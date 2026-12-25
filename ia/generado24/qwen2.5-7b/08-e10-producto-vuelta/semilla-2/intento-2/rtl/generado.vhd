library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity producto_vuelta is
    generic (
        W : positive := 16;
        F : natural := 15
    );
    port (
        clk, rst : in std_logic;
        a, b     : in signed(W-1 downto 0);
        y        : out signed(W-1 downto 0);
        desb     : out std_logic
    );
end entity producto_vuelta;

architecture Behavioral of producto_vuelta is
    constant UNO : unsigned(F downto 0) := to_unsigned(1, F+1);

    function redondea_par(p : integer; d : natural) return integer is
        variable q, r : integer;
    begin
        q := p / (2**d);
        r := p mod (2**d);
        if r > 2**(d-1) or (r = 2**(d-1) and p < 0) then
            return q + 1;
        else
            return q;
        end if;
    end function redondea_par;

    function producto(a, b : signed; W, F : positive) return integer_array is
        variable prod : signed(W*2-1 downto 0);
        variable y_reg : signed(W-1 downto 0);
        variable desb_reg : std_logic;
        variable q : signed(W-1 downto 0);
    begin
        prod := resize(unsigned(a) * unsigned(b), W*2);
        q := redondea_par(to_integer(prod), F);
        y_reg := (q + to_signed(1, W)) rem (2**W) - to_signed(1, W);
        if y_reg /= q then
            desb_reg := '1';
        else
            desb_reg := '0';
        end if;
        if abs(y_reg) = 2**(W-1) then
            y_reg := signed(resize(unsigned(-y_reg), W));
            desb_reg := '1';
        end if;
        return (to_integer(y_reg), to_integer(desb_reg));
    end function producto;

begin
    process(clk)
        variable prod : signed(W*2-1 downto 0);
        variable y_reg : signed(W-1 downto 0);
        variable desb_reg : std_logic;
        variable q : signed(W-1 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                y <= (others => '0');
                desb <= '0';
            else
                prod := resize(unsigned(a) * unsigned(b), W*2);
                q := redondea_par(to_integer(prod), F);
                y_reg := (q + to_signed(1, W)) rem (2**W) - to_signed(1, W);
                if y_reg /= q then
                    desb_reg := '1';
                else
                    desb_reg := '0';
                end if;
                if abs(y_reg) = 2**(W-1) then
                    y_reg := signed(resize(unsigned(-y_reg), W));
                    desb_reg := '1';
                end if;
                y <= y_reg;
                desb <= desb_reg;
            end if;
        end if;
    end process;
end architecture Behavioral;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity producto_vuelta is
    generic (
        W : positive := 16;
        F : natural := 15
    );
    port (
        clk, rst : in std_logic;
        a, b     : in signed(W-1 downto 0);
        y        : out signed(W-1 downto 0);
        desb     : out std_logic
    );
end entity producto_vuelta;

architecture Behavioral of producto_vuelta is
    constant UNO : unsigned(F downto 0) := to_unsigned(1, F+1);

begin
    process(clk)
        variable prod : signed(W*2-1 downto 0);
        variable y_reg : signed(W-1 downto 0);
        variable desb_reg : std_logic;
        variable q : signed(W-1 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                y <= (others => '0');
                desb <= '0';
            else
                prod := resize(unsigned(a) * unsigned(b), W*2);
                q := redondea_par(to_integer(prod), F);
                y_reg := (q + to_signed(1, W)) rem (2**W) - to_signed(1, W);
                if y_reg /= q then
                    desb_reg := '1';
                else
                    desb_reg := '0';
                end if;
                if abs(y_reg) = 2**(W-1) then
                    y_reg := signed(resize(unsigned(-y_reg), W));
                    desb_reg := '1';
                end if;
                y <= y_reg;
                desb <= desb_reg;
            end if;
        end if;
    end process;
end architecture Behavioral;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

module producto_vuelta (
    input clk,
    input rst,
    input [W-1:0] a,
    input [W-1:0] b,
    output reg [W-1:0] y,
    output reg desb
);
    reg [W*2-1:0] prod;
    reg [W-1:0] q, y_reg;
    reg desb_reg;

always @(posedge clk) begin
    if (rst) begin
        y <= 0;
        desb <= 0;
    end else begin
        prod = {a, b} * {a, b};
        q = redondea_par({prod}, F);
        y_reg = ({q, 1'b0} + {1'b0, 1'b0}) % (2**W) - {1'b0, W{1'b0}};
        if (y_reg != q) begin
            desb_reg = 1;
        end else begin
            desb_reg = 0;
        end
        if (abs(y_reg) == 2**(W-1)) begin
            y_reg = {~q, 1'b1};
            desb_reg = 1;
        end
        y <= y_reg;
        desb <= desb_reg;
    end
end always;

end module producto_vuelta;
