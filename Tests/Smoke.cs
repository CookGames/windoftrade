using System;
using System.Drawing;
class Smoke {
    static void Check(bool ok) {
        if(!ok) throw new Exception("Test failed");
    }
    static void Visit(Trade t,int id) {
        for(int i=0;i<200;i++){
            double dx=Trade.X[id]-t.x,dy=Trade.Y[id]-t.y;
            if(Math.Abs(dx)+Math.Abs(dy)<5) break;
            t.Walk(dx,dy,.1);
        }
        Check(t.Near==id);
    }
    static void Main(){
        var t=new Trade();
        Check(t.Near==0 && !t.Ferry() && !t.Exchange(0,false));
        for(int j=0;j<3;j++){
            for(int i=0;i<12;i++) Check(t.Exchange(0,true));
            Check(!t.Exchange(0,true));
            Visit(t,1);
            for(int i=0;i<12;i++) Check(t.Exchange(0,false));
            for(int i=0;i<12;i++) Check(t.Exchange(1,true));
            Visit(t,0);
            for(int i=0;i<12;i++) Check(t.Exchange(1,false));
        }
        Check(t.Won && t.Coins==568);
        t=new Trade();
        Visit(t,2); Visit(t,3);
        for(int i=0;i<100;i++) t.Walk(1,0,.1);
        Check(t.x<350 && !t.Exchange(1,true));
        Visit(t,3);
        t.Coins=19; Check(!t.Ferry());
        t.Coins=24; Check(t.Ferry() && t.Near==4);
        Check(t.Exchange(3,true) && !t.Exchange(3,true));
        Check(t.Ferry() && t.Coins==0 && t.Exchange(3,false) && t.Coins==9);
        var map=new Atlas(480,270).World();
        var hero=new Atlas(17,23).Hero(0);
        using(var image=new Bitmap(480,270)){
            for(int i=0;i<map.Pixels.Length;i++)
                image.SetPixel(i%480,i/480,Color.FromArgb(-16777216|map.Pixels[i]));
            for(int i=0;i<hero.Pixels.Length;i++) if(hero.Pixels[i]!=0)
                image.SetPixel(52+i%17,135+i/17,Color.FromArgb(-16777216|hero.Pixels[i]));
            image.Save("preview.png");
        }
        Console.WriteLine("OK: trade, victory, walking, coast, ferry, return fare, map");
    }
}
