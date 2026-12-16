from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from .. import models, schemas
from ..database import get_db
from ..security import current_user
from ..services import geo

router = APIRouter(prefix="/fields", tags=["fields"])


@router.get("", response_model=list[schemas.FieldOut])
def list_fields(db: Session = Depends(get_db), user=Depends(current_user)):
    return (
        db.query(models.Field)
        .filter_by(owner_id=user.id)
        .order_by(models.Field.id.desc())
        .all()
    )


@router.post("", response_model=schemas.FieldOut)
def create_field(
    body: schemas.FieldIn,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    name = body.name.strip()
    if not name:
        raise HTTPException(400, "Field name is required")
    try:
        boundary = geo.validate_boundary(body.boundary)
    except ValueError as exc:
        raise HTTPException(400, str(exc))

    area_m2 = geo.polygon_area_m2(boundary)
    f = models.Field(
        owner_id=user.id,
        name=name,
        boundary=boundary,
        area_m2=area_m2,
    )
    db.add(f)
    db.commit()
    db.refresh(f)
    return f


@router.put("/{field_id}", response_model=schemas.FieldOut)
def update_field(
    field_id: int,
    body: schemas.FieldUpdateIn,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    f = db.query(models.Field).filter_by(id=field_id, owner_id=user.id).first()
    if not f:
        raise HTTPException(404, "Field not found")
    if body.name is not None:
        name = body.name.strip()
        if not name:
            raise HTTPException(400, "Field name cannot be empty")
        f.name = name
    if body.boundary is not None:
        try:
            boundary = geo.validate_boundary(body.boundary)
        except ValueError as exc:
            raise HTTPException(400, str(exc))
        f.boundary = boundary
        f.area_m2 = geo.polygon_area_m2(boundary)

    db.commit()
    db.refresh(f)
    return f


@router.delete("/{field_id}")
def delete_field(
    field_id: int,
    db: Session = Depends(get_db),
    user=Depends(current_user),
):
    f = db.query(models.Field).filter_by(id=field_id, owner_id=user.id).first()
    if not f:
        raise HTTPException(404, "Field not found")
    db.delete(f)
    db.commit()
    return {"ok": True}
