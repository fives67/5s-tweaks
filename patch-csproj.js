const fs=require("fs");
const p="C:/Users/fives/OneDrive/Desktop/opti/5sTweaksApp/5sTweaks.csproj";
let x=fs.readFileSync(p,"utf8");
const block=`  <ItemGroup>`+"\n"+`    <Compile Remove="5sTweaksSetup/**" />`+"\n"+`  </ItemGroup>`+"\n";
if(!x.includes("Compile Remove")){
  x=x.replace("<Target Name=\"BuildGResources\"", block+"  <Target Name=\"BuildGResources\"");
  fs.writeFileSync(p,x);
  console.log("patched");
} else console.log("already");
