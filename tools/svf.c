void svf(const double*x,const double*g,double r,double*y,int n){double l=0,b=0;for(int i=0;i<n;i++){l+=g[i]*b;double h=x[i]-l-r*b;b+=g[i]*h;y[i]=b;}}
