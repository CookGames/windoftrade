using System;

public class Trade
{
    public static readonly string[] Towns = {"Trigales","Pinar","Villalba","Puerto Sol","Isla Sal"};
    public static readonly int[] X = {60,158,198,301,423}, Y = {155,74,207,133,145};
    public static readonly string[] Goods = {"Trigo","Madera","Tela","Sal"};
    public static readonly int[,] Price = {
        {4,12,16,14}, {10,5,14,12}, {9,13,7,15}, {8,10,17,9}, {13,14,19,4}
    };
    public const int Capacity=12, Goal=500, Fare=10;
    public int Coins=100, Count;
    public int[] Bag=new int[4];
    public double x=X[0], y=Y[0];
    public bool Island;
    public bool Won { get {return Coins>=Goal;} }
    public int Near {
        get {
            for(int i=0;i<X.Length;i++)
                if (Distance(x,y,X[i],Y[i])<=18) return i;
            return -1;
        }
    }
    public static double Distance(double a,double b,double c,double d) {
        return Math.Sqrt((a-c)*(a-c)+(b-d)*(b-d));
    }
    public static double Shore(double y) {
        return 331+9*Math.Sin(y*.06)+6*Math.Cos(y*.11);
    }
    public static double Land(double x,double y,bool island) {
        return island ? 47-Distance(x,(y-143)*.68,423,0)+3*Math.Sin(y*.19) : Shore(y)-x;
    }
    public void Walk(double dx,double dy,double dt) {
        double speed=54*Math.Min(.1,dt)/Math.Max(1,Distance(dx,dy,0,0));
        double a=Math.Max(8,Math.Min(472,x+dx*speed)), b=Math.Max(39,Math.Min(244,y+dy*speed));
        if(Land(a,y,Island)>4) x=a;
        if(Land(x,b,Island)>4) y=b;
    }
    public bool CanBuy(int i) {
        int town=Near;
        return town>=0 && Count<Capacity && Coins>=Price[town,i]+(Island?Fare:0);
    }
    public bool Exchange(int i,bool buy) {
        int town=Near;
        if(town<0 || (buy?!CanBuy(i):Bag[i]==0)) return false;
        int n=buy?1:-1;
        Coins-=Price[town,i]*n;
        Bag[i]+=n;
        Count+=n;
        return true;
    }
    public bool Ferry() {
        if(Near<3 || Coins<(Island?Fare:2*Fare)) return false;
        Coins-=Fare;
        Island=!Island;
        int to=Island?4:3;
        x=X[to]; y=Y[to];
        return true;
    }
}
