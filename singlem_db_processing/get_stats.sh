module load miniconda3
source activate seqkit_2.8.1

#BASE=/srv/db/singlem_packages/S3.metapackage_20220906.smpkg

#seqkit stats $BASE/*/*/graft*.faa | sed "s/.spkg.*faa//"

BASE=/srv/db/singlem_packages/S3.1.0.metapackage_20221209.smpkg.zb
BASE=/srv/db/singlem_packages/S3.2.0.GTDB_r214.metapackage_20230428.smpkg.zb
BASE=/srv/db/singlem_packages/S3.2.1.GTDB_r214.metapackage_20231006.smpkg.zb
BASE=/srv/db/singlem_packages/S3.4.0.GTDB_r220.metapackage_20240426.smpkg.zb
BASE=/srv/db/singlem_packages/S4.3.0.GTDB_r220.metapackage_20240523.smpkg.zb
BASE=/srv/db/singlem_packages/S5.4.0.GTDB_r226.metapackage_20250331.smpkg.zb
#/srv/db/singlem_packages/S3.1.0.metapackage_20221209.smpkg.zb/payload_directory/S3.10.ribosomal_protein_S19_rpsS
#/srv/db/singlem_packages/S3.1.0.metapackage_20221209.smpkg.zb/payload_directory/S3.54.serS.spkg/S3.54.serS/graftmyxtjfaar.faa
seqkit stats --tabular $BASE/*/*/*/*.faa | sed "s/.spkg.*faa//; s|.*/||;s/.gpkg//" | awk -F "\t" '{print $1"\t"$4"\t"$5"\t"$6"\t"$7"\t"$8}'
#seqkit stats $BASE/*/*/*/*.faa | sed "s/.spkg.*faa//; s|.*/||"
