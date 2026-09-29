import javax.xml.parsers.DocumentBuilderFactory;
import org.w3c.dom.Document;
import org.w3c.dom.Element;
import org.w3c.dom.NodeList;

import java.io.File;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.*;

public class Coverage {

    private static final String[] TYPES = {"CLASS", "METHOD", "LINE", "BRANCH"};

    public static void main(String[] args) throws Exception {
        Map<String, String> options = parseArgs(args);
        String repo = options.getOrDefault("repo", "C:/Users/R40369/Desktop/work/admin-be");
        List<String> classes = Arrays.stream(options.getOrDefault("classes", "").split(","))
                .map(String::trim).filter(s -> !s.isEmpty()).toList();
        boolean verbose = options.containsKey("verbose");
        if (classes.isEmpty()) {
            System.err.println("Usage: java Coverage.java --classes A,B [--repo path] [--csv out.csv] [--md out.md] [--verbose]");
            System.exit(1);
        }

        DocumentBuilderFactory factory = DocumentBuilderFactory.newInstance();
        factory.setFeature("http://apache.org/xml/features/nonvalidating/load-external-dtd", false);
        File jacocoXml = new File(repo, "target/site/jacoco/jacoco.xml");
        Document doc = factory.newDocumentBuilder().parse(jacocoXml);

        Map<String, Map<String, int[]>> rows = new TreeMap<>();
        Map<String, String> details = new TreeMap<>();
        Map<String, int[]> total = new HashMap<>();
        NodeList packages = doc.getElementsByTagName("package");
        for (int p = 0; p < packages.getLength(); p++) {
            Element pkg = (Element) packages.item(p);
            String pkgName = pkg.getAttribute("name").replace('/', '.');
            NodeList sourceFiles = pkg.getElementsByTagName("sourcefile");
            for (int i = 0; i < sourceFiles.getLength(); i++) {
                Element sourceFile = (Element) sourceFiles.item(i);
                String name = sourceFile.getAttribute("name").replace(".java", "");
                if (!classes.contains(name)) {
                    continue;
                }
                Map<String, int[]> counters = new HashMap<>();
                List<String> missedLines = new ArrayList<>();
                List<String> missedBranches = new ArrayList<>();
                NodeList children = sourceFile.getChildNodes();
                for (int k = 0; k < children.getLength(); k++) {
                    if (!(children.item(k) instanceof Element e)) {
                        continue;
                    }
                    if (e.getTagName().equals("counter")) {
                        int missed = Integer.parseInt(e.getAttribute("missed"));
                        int covered = Integer.parseInt(e.getAttribute("covered"));
                        counters.put(e.getAttribute("type"), new int[]{covered, missed + covered});
                        total.merge(e.getAttribute("type"), new int[]{covered, missed + covered},
                                (a, b) -> new int[]{a[0] + b[0], a[1] + b[1]});
                    } else if (e.getTagName().equals("line")) {
                        String nr = e.getAttribute("nr");
                        if (Integer.parseInt(e.getAttribute("mi")) > 0 && Integer.parseInt(e.getAttribute("ci")) == 0) {
                            missedLines.add(nr);
                        }
                        int mb = Integer.parseInt(e.getAttribute("mb"));
                        if (mb > 0) {
                            missedBranches.add(nr + "(" + mb + "/" + (mb + Integer.parseInt(e.getAttribute("cb"))) + ")");
                        }
                    }
                }
                String fqcn = pkgName + "." + name;
                rows.put(fqcn, counters);
                details.put(fqcn, "   missed lines: " + String.join(",", missedLines)
                        + "\n   missed branches: " + String.join(",", missedBranches));
            }
        }

        List<String> notFound = new ArrayList<>(classes);
        rows.keySet().forEach(fqcn -> notFound.remove(fqcn.substring(fqcn.lastIndexOf('.') + 1)));

        StringBuilder md = new StringBuilder("| Element | Class, % | Method, % | Line, % | Branch, % |\n|---|---|---|---|---|\n");
        StringBuilder csv = new StringBuilder("Element,\"Class, %\",\"Method, %\",\"Line, %\",\"Branch, %\"\n");
        rows.forEach((fqcn, counters) -> append(md, csv, fqcn, counters, false));
        append(md, csv, "Total", total, true);
        System.out.print(md);
        if (verbose) {
            details.forEach((fqcn, detail) -> System.out.println(fqcn.substring(fqcn.lastIndexOf('.') + 1) + "\n" + detail));
        }
        if (!notFound.isEmpty()) {
            System.out.println("NOT IN REPORT (class not executed or name mismatch): " + String.join(", ", notFound));
        }
        printTestResults(factory, new File(repo, "target/test-results/test"));

        if (options.containsKey("csv")) {
            Files.writeString(Path.of(options.get("csv")), csv.toString());
        }
        if (options.containsKey("md")) {
            Files.writeString(Path.of(options.get("md")), md.toString());
        }
    }

    private static void printTestResults(DocumentBuilderFactory factory, File dir) throws Exception {
        File[] results = dir.listFiles((d, n) -> n.endsWith(".xml"));
        int tests = 0;
        int failed = 0;
        for (File result : results == null ? new File[0] : results) {
            Element root = factory.newDocumentBuilder().parse(result).getDocumentElement();
            tests += Integer.parseInt(root.getAttribute("tests"));
            NodeList testCases = root.getElementsByTagName("testcase");
            for (int i = 0; i < testCases.getLength(); i++) {
                Element testCase = (Element) testCases.item(i);
                for (String tag : List.of("failure", "error")) {
                    NodeList errors = testCase.getElementsByTagName(tag);
                    for (int j = 0; j < errors.getLength(); j++) {
                        failed++;
                        String message = ((Element) errors.item(j)).getAttribute("message");
                        String className = testCase.getAttribute("classname");
                        System.out.println("FAIL " + className.substring(className.lastIndexOf('.') + 1) + "." + testCase.getAttribute("name")
                                + " :: " + (message.length() > 400 ? message.substring(0, 400) : message));
                    }
                }
            }
        }
        System.out.println("tests=" + tests + " failed=" + failed);
    }

    private static void append(StringBuilder md, StringBuilder csv, String name, Map<String, int[]> counters, boolean bold) {
        md.append("| ").append(bold ? "**" + name + "**" : name);
        csv.append(name);
        for (String type : TYPES) {
            int[] value = counters.getOrDefault(type, new int[]{0, 0});
            String pct = value[1] == 0 ? "100" : String.valueOf(Math.round(value[0] * 1000.0 / value[1]) / 10.0).replaceAll("\\.0$", "");
            String cell = pct + "% (" + value[0] + "/" + value[1] + ")";
            md.append(" | ").append(bold ? "**" + cell + "**" : cell);
            csv.append(",").append(cell);
        }
        md.append(" |\n");
        csv.append("\n");
    }

    private static Map<String, String> parseArgs(String[] args) {
        Map<String, String> options = new HashMap<>();
        for (int i = 0; i < args.length; i++) {
            if (!args[i].startsWith("--")) {
                continue;
            }
            String key = args[i].substring(2);
            boolean hasValue = i + 1 < args.length && !args[i + 1].startsWith("--");
            options.put(key, hasValue ? args[++i] : "true");
        }
        return options;
    }
}
