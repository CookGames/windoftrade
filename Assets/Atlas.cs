using System;

// Pixel coordinates start in the top left, like the game's interface.
public class Atlas {
    public readonly int W,H;
    public int[] Pixels;
    Random rng=new Random(24);
    const int Ink=0x342d32, Wood=0x844b33, Gold=0xffd26a;
    public Atlas(int w,int h) { W=w; H=h; Pixels=new int[w*h]; }
    void Box(int x,int y,int w,int h,int color) {
        for(int j=Math.Max(0,y);j<Math.Min(H,y+h);j++)
            for(int i=Math.Max(0,x);i<Math.Min(W,x+w);i++)
                Pixels[j*W+i]=color;
    }
    void Oval(int x,int y,int w,int h,int color) {
        for(int i=-h;i<=h;i++) {
            int r=(int)(w*Math.Sqrt(1.0-i*i/(double)(h*h)));
            Box(x-r,y+i,2*r+1,1,color);
        }
    }
    void Road(int a,int b) {
        for(int j=0;j<2;j++)
            for(int i=0;i<=200;i++) {
                double t=i*.005;
                int x=(int)(Trade.X[a]*(1-t)+Trade.X[b]*t+5*Math.Sin(t*Math.PI*4));
                int y=(int)(Trade.Y[a]*(1-t)+Trade.Y[b]*t+4*Math.Sin(t*Math.PI*2));
                Oval(x,y,5-j,5-j,j==0?0xab894e:0xe9c17b);
            }
    }
    void Pine(int x,int y) {
        Oval(x+2,y,6,2,0x557638);
        Box(x-1,y-6,3,7,Wood);
        for(int k=0;k<2;k++)
            for(int j=0;j<9;j++) {
                int w=j*2/3;
                Box(x-w,y-16+k*5+j,2*w+1,1,0x214d38);
                Box(x-w,y-16+k*5+j,w+1,1,k==0?0x4d8941:0x397040);
            }
    }
    void House(int x,int y,int roof) {
        Oval(x,y,14,4,0x75663e);
        Box(x-9,y-12,19,13,Ink);
        Box(x-8,y-11,17,10,0xffdea0);
        Box(x+5,y-21,3,9,Wood);
        for(int j=0;j<9;j++){
            Box(x-7-j/2,y-20+j,15+j/2*2,1,roof);
            Box(x-7-j/2,y-20+j,2,1,0xffac57);
        }
        Box(x-11,y-12,23,2,Wood);
        Box(x-2,y-7,5,8,Ink);
        for(int i=-6;i<=6;i+=12) Box(x+i-1,y-8,3,4,0x435063);
    }
    public Atlas World() {
        for(int y=0;y<H;y++) for(int x=0;x<W;x++) {
            double d=Math.Max(Trade.Land(x,y,false),Trade.Land(x,y,true));
            double f=Math.Sin(x*.07)+Math.Cos(y*.11)+.4*Math.Sin((x+y)*.19);
            Pixels[y*W+x]=d< -14?0x226681:d< -6?0x30859b:d< -2?0x55afac:d<0?0xfff1bd:
                d<6?0xf6d885:f<-.6?0x84a344:f>.7?0xa9bb54:0x95af4c;
        }
        for(int i=0;i<5500;i++) {
            int x=rng.Next(W),y=rng.Next(H);
            double d=Math.Max(Trade.Land(x,y,false),Trade.Land(x,y,true));
            if(d>8) Box(x,y,2,1,i%2==0?0xb8c65c:0x809739);
            if(d< -4 && i%5==0) Box(x,y,rng.Next(2,8),1,0x4595a4);
        }
        for(int i=0;i<4;i++){
            int x=13+35*(i%2),y=77+23*(i/2);
            Box(x,y,32,20,0xa96836);
            for(int j=1;j<32;j+=4) Box(x+j,y,3,18,0xedb442);
        }
        Road(0,1); Road(0,2); Road(1,2); Road(1,3); Road(2,3);
        for(int i=0;i<450;i++){
            int x=rng.Next(325),y=rng.Next(H);
            if(y<34 || y>250 || x<36 && y>180 || Trade.Distance(x,y,116,69)<30 ||
                Trade.Distance(x,y,277,224)<39 || Trade.Distance(x,y,75,220)<24)
                Pine(x,y);
        }
        for(int i=0;i<5;i++){
            int x=Trade.X[i],y=Trade.Y[i];
            Oval(x,y,17,9,0xe9c17b);
            House(x-11,y-6,0xb64930);
            House(x+10,y-9,i%2==0?0x486074:0xa43d2b);
            Box(x+19,y-38,1,22,Ink); Box(x+20,y-38,8,5,Gold);
        }
        for(int j=0;j<2;j++) for(int i=0;i<10;i++)
            Box((j==0?314:363)+i*5,128+j*12,4,10,0xb7713e);
        for(int i=0;i<5;i++) Box(343+i,134+i,20-2*i,1,Wood);
        Box(351,115,1,20,Ink);
        for(int i=0;i<15;i++) Box(352,117+i,1+i/2,1,0xffedc4);
        Box(352,115,6,2,0xdb4a34);
        return this;
    }
    public Atlas Hero(int step) {
        Oval(8,20,7,2,0x655134);
        Box(5,16,3,5-step,Ink); Box(10,16,3,4+step,Ink);
        Box(3,10,11,8,Ink); Box(4,11,9,6,0x326092);
        Box(2,11,4,6,Wood); Box(2,11,4,2,Gold);
        Box(5,4,9,7,Ink); Box(7,6,7,5,0xffbb7a);
        Box(11,7,1,2,Ink); Box(5,11,9,2,0xe14029);
        Box(4,1,9,5,Ink); Box(5,2,7,3,0xba6035);
        Box(2,5,14,2,Ink); Box(4,4,9,1,Gold);
        return this;
    }
}
