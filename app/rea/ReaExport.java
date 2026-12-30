// Export rozboru pre Qwen4: funkcie s dekompilaciou, texty, importy. Parameter: vystupny subor JSON.
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.data.StringDataInstance;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
public class ReaExport extends GhidraScript {
  static String q(String s) {
    if (s == null) return "null";
    StringBuilder b = new StringBuilder("\"");
    for (char c : s.toCharArray()) {
      if (c == '"' || c == '\\') b.append('\\').append(c);
      else if (c < 32 || (c >= 0x7f && c < 0xa0) || Character.isSurrogate(c)) b.append(String.format("\\u%04x", (int) c));
      else b.append(c);
    }
    return b.append('"').toString();
  }
  static String l(Collection<String> x) { StringJoiner j = new StringJoiner(",", "[", "]"); for (String s : x) j.add(q(s)); return j.toString(); }
  public void run() throws Exception {
    long koniec = System.currentTimeMillis() + Long.parseLong(getScriptArgs()[1]) * 1000L;
    try (PrintWriter w = new PrintWriter(new OutputStreamWriter(new FileOutputStream(getScriptArgs()[0]), StandardCharsets.UTF_8))) {
      FunctionManager fm = currentProgram.getFunctionManager();
      w.print("{\"language\":" + q(currentProgram.getLanguageID().toString()) + ",\"compiler\":" + q(currentProgram.getCompilerSpec().getCompilerSpecID().toString()) + ",\"format\":" + q(currentProgram.getExecutableFormat()) + ",\"image_base\":" + q(currentProgram.getImageBase().toString()));
      Set<String> imp = new TreeSet<>(); for (Function f : fm.getExternalFunctions()) imp.add(f.getName());
      w.print(",\"imports\":" + l(imp) + ",\"strings\":[");
      boolean p = true; int n = 0;
      for (Data d : currentProgram.getListing().getDefinedData(true)) {
        if (monitor.isCancelled() || n >= 20000) break;
        if (!StringDataInstance.isString(d)) continue;
        String s = StringDataInstance.getStringDataInstance(d).getStringValue(); if (s == null || s.isEmpty()) continue;
        Set<String> r = new TreeSet<>();
        for (Reference x : currentProgram.getReferenceManager().getReferencesTo(d.getAddress())) { Function f = fm.getFunctionContaining(x.getFromAddress()); if (f != null && r.size() < 12) r.add(f.getName()); }
        w.print((p ? "" : ",\n") + "{\"address\":" + q(d.getAddress().toString()) + ",\"value\":" + q(s.length() > 1000 ? s.substring(0, 1000) : s) + ",\"used_by\":" + l(r) + "}"); p = false; n++;
      }
      w.print("],\"functions\":["); p = true;
      DecompInterface di = new DecompInterface(); di.openProgram(currentProgram); int bez = 0;
      for (Function f : fm.getFunctions(true)) {
        if (monitor.isCancelled()) break;
        Set<String> a = new TreeSet<>(), b = new TreeSet<>();
        for (Function x : f.getCallingFunctions(monitor)) a.add(x.getName()); for (Function x : f.getCalledFunctions(monitor)) b.add(x.getName());
        String c = null;
        if (!f.isThunk() && System.currentTimeMillis() < koniec) { DecompileResults r = di.decompileFunction(f, 30, monitor); if (r != null && r.getDecompiledFunction() != null) c = r.getDecompiledFunction().getC(); }
        if (c == null && !f.isThunk()) bez++;
        w.print((p ? "" : ",\n") + "{\"name\":" + q(f.getName()) + ",\"address\":" + q(f.getEntryPoint().toString()) + ",\"size\":" + f.getBody().getNumAddresses() + ",\"thunk\":" + f.isThunk() + ",\"callers\":" + l(a) + ",\"callees\":" + l(b) + ",\"c\":" + q(c) + "}"); p = false;
      }
      w.print("],\"not_decompiled\":" + bez + "}");
    }
  }
}
