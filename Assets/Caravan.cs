using UnityEngine;

public class Caravan : MonoBehaviour {
    Trade game=new Trade();
    Texture2D map;
    Texture2D[] heroes=new Texture2D[2];
    bool market, left, moving;
    GUIStyle text, title, button;
    static Texture2D Texture(Atlas a) {
        var t=new Texture2D(a.W,a.H,TextureFormat.RGBA32,false);
        t.filterMode=FilterMode.Point;
        var pixels=new Color32[a.W*a.H];
        for(int y=0;y<a.H;y++) for(int x=0;x<a.W;x++) {
            int c=a.Pixels[y*a.W+x];
            pixels[(a.H-1-y)*a.W+x]=new Color32((byte)(c>>16),(byte)(c>>8),(byte)c,(byte)(c==0?0:255));
        }
        t.SetPixels32(pixels);
        t.Apply(false,true);
        return t;
    }
    void Awake() {
        var cam=gameObject.AddComponent<Camera>();
        cam.clearFlags=CameraClearFlags.SolidColor;
        cam.backgroundColor=new Color(.05f,.1f,.14f);
        cam.orthographic=true;
        map=Texture(new Atlas(480,270).World());
        for(int i=0;i<2;i++) heroes[i]=Texture(new Atlas(17,23).Hero(i));
    }
    void OnDestroy() {
        Destroy(map);
        foreach(var t in heroes) Destroy(t);
    }
    void Update() {
        moving=false;
        if(game.Won) return;
        if(Input.GetKeyDown(KeyCode.Escape)) market=false;
        if(Input.GetKeyDown(KeyCode.E) && game.Near>=0) market=!market;
        if(market) return;
        int dx=(Input.GetKey(KeyCode.D)||Input.GetKey(KeyCode.RightArrow)?1:0)
            -(Input.GetKey(KeyCode.A)||Input.GetKey(KeyCode.LeftArrow)?1:0);
        int dy=(Input.GetKey(KeyCode.S)||Input.GetKey(KeyCode.DownArrow)?1:0)
            -(Input.GetKey(KeyCode.W)||Input.GetKey(KeyCode.UpArrow)?1:0);
        moving=dx!=0||dy!=0;
        if(dx!=0) left=dx<0;
        game.Walk(dx,dy,Time.deltaTime);
    }
    void Panel(float x,float y,float w,float h) {
        GUI.color=new Color(.07f,.13f,.16f,.96f);
        GUI.DrawTexture(new Rect(x,y,w,h),Texture2D.whiteTexture);
        GUI.color=Color.white;
    }
    void Label(float x,float y,float w,string value,bool big=false) {
        GUI.Label(new Rect(x,y,w,32),value,big?title:text);
    }
    bool Click(int x,int y,int w,string label,bool active=true) {
        GUI.enabled=active;
        bool pressed=GUI.Button(new Rect(x,y,w,36),label,button);
        GUI.enabled=true;
        return pressed;
    }
    void OnGUI() {
        if(text==null) {
            text=new GUIStyle(GUI.skin.label){fontSize=16,alignment=TextAnchor.MiddleCenter};
            text.normal.textColor=Color.white;
            title=new GUIStyle(text){fontSize=21,fontStyle=FontStyle.Bold};
            title.normal.textColor=new Color(1,.83f,.46f);
            button=new GUIStyle(GUI.skin.button){fontSize=16};
        }
        Matrix4x4 original=GUI.matrix;
        float scale=Mathf.Min(Screen.width/960f,Screen.height/540f);
        GUI.matrix=Matrix4x4.TRS(new Vector3((Screen.width-960*scale)/2,(Screen.height-540*scale)/2,0),Quaternion.identity,Vector3.one*scale);
        GUI.DrawTexture(new Rect(0,0,960,540),map);
        for(int i=0;i<5;i++){
            int x=Trade.X[i]*2-55,y=Trade.Y[i]*2-90;
            Panel(x,y,110,28);
            Label(x,y-2,110,Trade.Towns[i]);
        }
        float px=(float)game.x*2,py=(float)game.y*2;
        var before=GUI.matrix;
        if(left) GUIUtility.ScaleAroundPivot(new Vector2(-1,1),new Vector2(px,py));
        GUI.DrawTexture(new Rect(px-17,py-40,34,46),heroes[moving?(int)(Time.time*8)%2:0]);
        GUI.matrix=before;
        Panel(0,0,960,46);
        Label(10,6,220,"WIND OF TRADE",true);
        Label(345,6,300,"Oro   "+game.Coins+" / "+Trade.Goal,true);
        Label(730,6,210,"Carga   "+game.Count+" / "+Trade.Capacity);
        int town=game.Near;
        Panel(0,500,960,40);
        Label(0,504,960,market?"Esc   ·   Salir del mercado":"WASD o flechas   ·   Caminar      |      "+
            (town<0?"Acércate a una población para comerciar":"E   ·   Mercado de "+Trade.Towns[town]));
        if(game.Won) {
            Panel(245,182,470,176);
            Label(245,212,470,"¡Objetivo cumplido!  "+game.Coins+" de oro",true);
            if(Click(380,280,200,"Nueva partida")) { game=new Trade(); market=false; }
        } else if(market && town>=0) Market(town);
        GUI.matrix=original;
    }
    void Market(int town) {
        Panel(115,63,730,416);
        Label(125,77,710,"Mercado de "+Trade.Towns[town],true);
        Label(130,123,110,"Producto"); Label(236,123,80,"Precio");
        Label(315,123,80,"Carga"); Label(620,123,205,"Mejor venta");
        for(int i=0;i<4;i++){
            int y=160+48*i;
            int best=0;
            for(int j=1;j<5;j++) if(Trade.Price[j,i]>Trade.Price[best,i]) best=j;
            Label(130,y,110,Trade.Goods[i]); Label(236,y,80,Trade.Price[town,i].ToString());
            Label(315,y,80,game.Bag[i].ToString());
            if(Click(400,y,105,"Comprar",game.CanBuy(i))) game.Exchange(i,true);
            if(Click(515,y,105,"Vender",game.Bag[i]>0)) game.Exchange(i,false);
            Label(620,y,205,Trade.Towns[best]+" · "+Trade.Price[best,i]);
        }
        if(town>=3) {
            Label(120,356,720,"Pasaje de 10 de oro por trayecto. En la isla se reservan 10 para volver.");
            if(Click(150,410,340,"Barco a "+Trade.Towns[game.Island?3:4],game.Coins>=(game.Island?10:20)))
                market=!game.Ferry();
        } else Label(130,399,460,"Compra barato y viaja para vender más caro.");
        if(Click(615,410,190,"Continuar a pie")) market=false;
    }
}
