"""Compile approved development requests into Helm and Terraform inputs."""
import json
import re
from pathlib import Path
import yaml

def compile_request(data):
    if not isinstance(data, dict) or set(data) != {"apiVersion","kind","metadata","spec"}:
        raise ValueError("Unexpected request structure")
    if (data["apiVersion"],data["kind"]) != ("platformforge.io/v1alpha1","ServiceRequest"):
        raise ValueError("Unsupported request")
    meta, spec = data["metadata"], data["spec"]
    if not isinstance(meta,dict) or set(meta) != {"name"}:
        raise ValueError("Missing service name")
    name = meta["name"]
    if not isinstance(name,str) or not re.fullmatch("[a-z][a-z0-9-]{1,29}[a-z0-9]",name):
        raise ValueError("Invalid service name")
    fixed = dict(owner="group:default/team-payments",language="python-fastapi",
                 environment="dev",dataClassification="internal")
    if not isinstance(spec,dict) or set(spec) != set(fixed)|{"dependencies","profile"} or any(spec[k]!=v for k,v in fixed.items()):
        raise ValueError("Only internal payments development APIs are supported")
    deps = spec["dependencies"]
    if (not isinstance(deps,dict) or set(deps)!={"storage","postgres"}
            or deps["postgres"] is not False or type(deps["storage"]) is not bool):
        raise ValueError("Only optional storage is supported")
    if spec["profile"] not in ("small","medium"):
        raise ValueError("Unknown profile")
    return name, {"team":"team-payments","replicas":1 if spec["profile"]=="small" else 2}, deps["storage"]

def generate(source, output):
    services = {}
    for path in sorted(source.glob("*.yaml")):
        if path.is_symlink():
            raise ValueError("Unexpected link")
        name, values, storage = compile_request(yaml.safe_load(path.read_text()))
        if name != path.stem:
            raise ValueError("Request filename must match service")
        services[name]=(values,storage)
    if not services:
        raise ValueError("No requests found")
    output.mkdir(parents=True,exist_ok=True)
    for name,(values,_) in services.items():
        (output/f"{name}.yaml").write_text(yaml.safe_dump(values))
    buckets = [n for n,(_,storage) in services.items() if storage]
    (output/"services.tfvars.json").write_text(json.dumps({"storage_services":buckets},indent=2)+"\n")
    print(f"Compiled {len(services)} service requests")

if __name__ == "__main__":
    generate(Path("requests"),Path("out"))
